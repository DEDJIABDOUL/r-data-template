# ==============================================================================
# R/survival_analysis.R
# ------------------------------------------------------------------------------
# Kaplan-Meier and Cox proportional-hazards analysis, extracted from
# section 21 of templates/analyse_donnees_template.R. Requires the
# 'survival' package (and optionally 'survminer' for the plots).
#
# KEY CONCEPTS (kept from the template):
#   Right censoring: the subject had not experienced the event by the end of
#     follow-up (lost to follow-up, study ended). Their partial information
#     is retained: that is the whole point of survival analysis.
#   HR (hazard ratio): ratio of instantaneous risks.
#     HR > 1 = increased risk | HR < 1 = protective effect.
#   Proportional-hazards assumption: the HR is constant over time.
#     ALWAYS verify with cox.zph() / [check_proportional_hazards()].
# ==============================================================================

#' Fit Kaplan-Meier survival curves and the log-rank test
#'
#' @param df A data frame.
#' @param time_var Name of the follow-up time column.
#' @param event_var Name of the event column (`0` = censored, `1` = event
#'   observed).
#' @param group_var Name of the grouping column for stratified curves and
#'   the log-rank test.
#'
#' @return A list with `fit` (`survival::survfit` object), `logrank`
#'   (`survival::survdiff` object) and `p_logrank` (numeric p-value).
#' @export
fit_kaplan_meier <- function(df, time_var, event_var, group_var) {
  if (!has_pkg("survival")) stop("Package 'survival' is required.")
  d <- df
  if (is.factor(d[[event_var]])) d[[event_var]] <- as.numeric(d[[event_var]]) - 1

  surv_obj <- survival::Surv(time = d[[time_var]], event = d[[event_var]])
  formule  <- stats::as.formula(paste("surv_obj ~", group_var))
  fit      <- survival::survfit(formule, data = d)
  logrank  <- survival::survdiff(formule, data = d)
  p_logrank <- 1 - stats::pchisq(logrank$chisq, df = length(logrank$n) - 1)

  list(fit = fit, logrank = logrank, p_logrank = p_logrank)
}

#' Plot Kaplan-Meier survival curves
#'
#' Requires the `survminer` package; falls back to base `plot()` on the
#' `survfit` object if unavailable.
#'
#' @param km_fit Result of [fit_kaplan_meier()]$fit.
#' @param df The data frame passed to [fit_kaplan_meier()].
#' @param group_var Name of the grouping column (used for the legend title).
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A `survminer::ggsurvplot` object (or `NULL` if `survminer` is not
#'   installed and base plotting was used instead).
#' @export
plot_kaplan_meier <- function(km_fit, df, group_var, palette = default_palette()) {
  if (!has_pkg("survminer")) {
    plot(km_fit, main = "Kaplan-Meier survival curves")
    return(invisible(NULL))
  }
  survminer::ggsurvplot(
    km_fit, data = df, pval = TRUE, conf.int = TRUE,
    risk.table = TRUE, risk.table.height = .28,
    palette = palette[seq_len(max(2, length(km_fit$strata %||% 2)))],
    xlab = "Follow-up time", ylab = "Survival probability",
    title = "Kaplan-Meier survival curves", legend.title = group_var,
    surv.median.line = "hv", ggtheme = theme_projet())
}

#' Fit a Cox proportional-hazards model
#'
#' @param df A data frame.
#' @param time_var,event_var See [fit_kaplan_meier()].
#' @param covariates Character vector of adjustment covariates. As a rule of
#'   thumb, keep to roughly 10 events per covariate.
#'
#' @return A list with `model` (`survival::coxph` object) and
#'   `hazard_ratios` (tidy table, when `broom` is available).
#' @export
fit_cox_model <- function(df, time_var, event_var, covariates) {
  if (!has_pkg("survival")) stop("Package 'survival' is required.")
  d <- df
  if (is.factor(d[[event_var]])) d[[event_var]] <- as.numeric(d[[event_var]]) - 1

  surv_obj <- survival::Surv(time = d[[time_var]], event = d[[event_var]])
  formule  <- stats::as.formula(paste("surv_obj ~", paste(covariates, collapse = " + ")))
  model    <- survival::coxph(formule, data = d)

  hr_table <- tryCatch({
    tb <- as.data.frame(broom::tidy(model, exponentiate = TRUE, conf.int = TRUE))
    names(tb)[names(tb) == "estimate"] <- "hazard_ratio"
    tb$p_formatee <- format_p(tb$p.value)
    tb
  }, error = function(e) NULL)

  list(model = model, hazard_ratios = hr_table)
}

#' Check the proportional-hazards assumption
#'
#' H0: the proportional-hazards assumption holds (p > 0.05). If violated:
#' consider stratification, time-dependent covariates, or a competing-risks
#' model.
#'
#' @param cox_model A `survival::coxph` object.
#'
#' @return A `survival::cox.zph` object.
#' @export
check_proportional_hazards <- function(cox_model) {
  survival::cox.zph(cox_model)
}
