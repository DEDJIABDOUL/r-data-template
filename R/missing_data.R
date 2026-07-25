# ==============================================================================
# R/missing_data.R
# ------------------------------------------------------------------------------
# Missing-value quantification and handling strategies, extracted from
# section 08 of templates/analyse_donnees_template.R.
#
# Methodological reminder kept from the template:
#   MCAR (missing completely at random) -> dropping rows is acceptable
#   MAR  (missing conditionally)        -> imputation is recommended
#   MNAR (missing not at random)        -> requires dedicated modelling
#   Dropping rows without justification introduces SELECTION BIAS.
# ==============================================================================

#' Summarise missing values per column
#'
#' @param df A data frame.
#'
#' @return A data frame with `variable`, `n_manquants`, `pct_manquants`,
#'   sorted by decreasing percentage of missing values.
#' @export
summarise_missing <- function(df) {
  na_summary <- data.frame(
    variable      = names(df),
    n_manquants   = vapply(df, function(x) sum(is.na(x)), integer(1)),
    pct_manquants = round(vapply(df, function(x) mean(is.na(x)), numeric(1)) * 100, 2),
    row.names     = NULL
  )
  na_summary[order(-na_summary$pct_manquants), ]
}

#' Impute missing values with median (numeric) / mode (categorical)
#'
#' Simple single imputation. For inference-grade analyses where missingness
#' is non-trivial, prefer multiple imputation (see `strategy = "mice"` in
#' [handle_missing()]).
#'
#' @param df A data frame.
#'
#' @return `df` with `NA`s replaced.
#' @export
impute_median_mode <- function(df) {
  for (v in names(df)) {
    x <- df[[v]]
    if (!anyNA(x)) next
    if (is.numeric(x)) {
      df[[v]][is.na(x)] <- stats::median(x, na.rm = TRUE)
    } else if (is.factor(x) || is.character(x)) {
      mode_val <- names(sort(table(x), decreasing = TRUE))[1]
      df[[v]][is.na(x)] <- mode_val
    }
  }
  df
}

#' Apply a missing-data handling strategy
#'
#' @param df A data frame.
#' @param strategy One of:
#'   * `"none"` — leave `NA`s untouched.
#'   * `"drop_rows"` — listwise deletion (`stats::na.omit()`).
#'   * `"drop_cols"` — drop columns whose missing proportion exceeds
#'     `col_threshold`.
#'   * `"median_mode"` — single imputation, see [impute_median_mode()].
#'   * `"mice"` — multiple imputation via chained equations
#'     (`mice` package); falls back to `"median_mode"` with a warning if
#'     `mice` is not installed. Only the first completed dataset is
#'     returned — for a rigorous analysis, pool estimates across all `m`
#'     imputations instead.
#' @param col_threshold Missing-proportion threshold used by `"drop_cols"`.
#' @param seed Random seed forwarded to `mice::mice()`.
#'
#' @return The data frame after applying the chosen strategy.
#' @export
handle_missing <- function(df, strategy = "median_mode", col_threshold = 0.30,
                           seed = 123) {
  out <- switch(
    strategy,
    "none"        = df,
    "drop_rows"   = stats::na.omit(df),
    "drop_cols"   = df[, vapply(df, function(x) mean(is.na(x)) <= col_threshold,
                                logical(1)), drop = FALSE],
    "median_mode" = impute_median_mode(df),
    "mice" = {
      if (has_pkg("mice")) {
        imp <- mice::mice(df, m = 5, method = "pmm", printFlag = FALSE, seed = seed)
        mice::complete(imp, 1)
      } else {
        warning("Package 'mice' not installed: falling back to median/mode imputation.")
        impute_median_mode(df)
      }
    },
    stop("Unknown missing-data strategy: ", strategy)
  )
  as.data.frame(out)
}
