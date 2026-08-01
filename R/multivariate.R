# ==============================================================================
# R/multivariate.R
# ------------------------------------------------------------------------------
# Multivariable regression (INFERENCE, not prediction), extracted from
# section 16 of templates/analyse_donnees_template.R.
#
# FUNDAMENTAL DIFFERENCE with R/machine_learning.R:
#   multivariate.R = INFERENCE  -> understand and quantify associations
#                                  (model fit on ALL the data, OR/beta + CI).
#   machine_learning.R = PREDICTION -> measure performance on unseen data
#                                  (train/test split, cross-validation).
#   These are two distinct objectives; do not conflate them in a write-up.
# ==============================================================================

#' Fit a multiple logistic regression model
#'
#' @param df A data frame.
#' @param target_var Name of the binary outcome column.
#' @param predictors Character vector of predictor column names.
#' @param select_aic Perform bidirectional stepwise AIC selection on top of
#'   the full model. WARNING: automatic selection biases p-values and
#'   confidence intervals; in clinical research a model specified a priori
#'   on biological grounds is preferred, with stepwise selection kept
#'   exploratory. Separately: `stats::step()` compares the AIC of models
#'   with different covariates; if those covariates have non-overlapping
#'   missingness, `glm()`'s default complete-case handling would silently
#'   refit each candidate on a *different* subset, making the AIC values
#'   `step()` compares invalid (see `?step`, and the worked example in
#'   `tests/testthat/test-models.R` showing a genuinely relevant predictor
#'   made to look artificially better purely by recovering the rows its own
#'   missingness had excluded). `fit_logistic_model()` avoids this by
#'   restricting to one common complete-case subset (`target_var` +
#'   `predictors`) up front, so every candidate model along the search is
#'   fit on the same N.
#'
#' @return A list with `model` (the full `glm` object), `model_selected`
#'   (after AIC selection, or identical to `model` if `select_aic = FALSE`),
#'   and `formula`.
#' @export
fit_logistic_model <- function(df, target_var, predictors, select_aic = TRUE) {
  vars_used <- c(target_var, predictors)
  n_avant <- nrow(df)
  df <- df[stats::complete.cases(df[, vars_used, drop = FALSE]), , drop = FALSE]
  n_exclues <- n_avant - nrow(df)
  if (n_exclues > 0) {
    message("[fit_logistic_model] ", n_exclues, " row(s) with a missing value in '",
            target_var, "' or in a predictor were excluded, so every candidate model ",
            "considered by stepwise selection is fit on the same, consistent sample ",
            "(see ?step).")
  }

  y <- df[[target_var]]
  if (!is.factor(y)) df[[target_var]] <- as.factor(y)

  formule <- stats::as.formula(paste(target_var, "~", paste(predictors, collapse = " + ")))
  model <- stats::glm(formule, data = df, family = stats::binomial)

  model_selected <- if (isTRUE(select_aic)) {
    tryCatch(stats::step(model, direction = "both", trace = 0), error = function(e) model)
  } else {
    model
  }

  list(model = model, model_selected = model_selected, formula = formule)
}

#' Odds-ratio table (with 95% CI) from a fitted logistic model
#'
#' @param model A `glm` object with `family = binomial`.
#' @param alpha Significance threshold used for the `interpretation` column.
#'
#' @return A data frame with `term`, `odds_ratio`, `conf.low`, `conf.high`,
#'   `p.value`, `interpretation` (`"Risk factor"` / `"Protective factor"` /
#'   `"Not significant"`), `p_formatee`.
#' @export
odds_ratio_table <- function(model, alpha = 0.05) {
  or_table <- tryCatch({
    if (has_pkg("broom")) {
      tb <- broom::tidy(model, exponentiate = TRUE, conf.int = TRUE)
      names(tb)[names(tb) == "estimate"] <- "odds_ratio"
      as.data.frame(tb)
    } else {
      ci <- suppressMessages(stats::confint(model))
      data.frame(term = names(stats::coef(model)), odds_ratio = exp(stats::coef(model)),
                 conf.low = exp(ci[, 1]), conf.high = exp(ci[, 2]),
                 p.value = summary(model)$coefficients[, 4], row.names = NULL)
    }
  }, error = function(e) NULL)
  if (is.null(or_table)) return(NULL)

  or_table$interpretation <- ifelse(
    or_table$p.value >= alpha, "Not significant",
    ifelse(or_table$odds_ratio > 1, "Risk factor", "Protective factor"))
  or_table$p_formatee <- format_p(or_table$p.value)
  or_table
}

#' Forest plot of odds ratios (log scale, 95% CI)
#'
#' Standard epidemiological representation: OR with confidence interval on a
#' log10 x-axis; OR = 1 marks the absence of effect.
#'
#' @param or_table A table produced by [odds_ratio_table()].
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object, or `NULL` if no finite estimate is available.
#' @export
plot_forest_or <- function(or_table, palette = default_palette()) {
  fp <- or_table[or_table$term != "(Intercept)", ]
  fp <- fp[is.finite(fp$conf.low) & is.finite(fp$conf.high), ]
  if (nrow(fp) == 0) return(NULL)

  ggplot2::ggplot(fp, ggplot2::aes(x = odds_ratio, y = stats::reorder(term, odds_ratio))) +
    ggplot2::geom_vline(xintercept = 1, linetype = "dashed", colour = "grey40") +
    # geom_errorbarh() was deprecated in ggplot2 4.0; geom_errorbar() with
    # orientation = "y" is the direct (horizontal) replacement.
    ggplot2::geom_errorbar(ggplot2::aes(xmin = conf.low, xmax = conf.high),
                           orientation = "y", width = .2, colour = palette[1]) +
    ggplot2::geom_point(ggplot2::aes(colour = interpretation), size = 3) +
    ggplot2::scale_x_log10() +
    ggplot2::scale_colour_manual(values = c("Risk factor" = palette[2],
                                            "Protective factor" = palette[3],
                                            "Not significant" = "grey55")) +
    ggplot2::labs(title = "Adjusted odds ratios (logistic regression)",
                  subtitle = "Log scale | 95% CI | OR = 1: no effect",
                  x = "Odds ratio (95% CI)", y = NULL, colour = NULL)
}

#' Fit a multiple linear regression model
#'
#' @param df A data frame.
#' @param target_var Name of the continuous outcome column.
#' @param predictors Character vector of predictor column names.
#'
#' @return A list with `model` (the `lm` object), `formula` and, when
#'   `broom` is available, `coefficients` (tidy coefficient table with 95%
#'   CI).
#' @export
fit_linear_model <- function(df, target_var, predictors) {
  formule <- stats::as.formula(paste(target_var, "~", paste(predictors, collapse = " + ")))
  model <- stats::lm(formule, data = df)
  coef_table <- tryCatch({
    tb <- as.data.frame(broom::tidy(model, conf.int = TRUE))
    tb$p_formatee <- format_p(tb$p.value)
    tb
  }, error = function(e) NULL)
  list(model = model, formula = formule, coefficients = coef_table)
}
