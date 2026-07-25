# ==============================================================================
# R/transformation.R
# ------------------------------------------------------------------------------
# Derived-variable helpers, extracted from section 10 of
# templates/analyse_donnees_template.R.
#
# NOTE: global normalisation/scaling for Machine Learning is intentionally
# NOT done here. It belongs INSIDE the caret pipeline (see
# R/machine_learning.R), so that scaling parameters are learned on the
# training fold only and never leak information from the test set.
# ==============================================================================

#' Discretise a numeric variable into labelled age/value classes
#'
#' Generalises the "age class" example from the template to any numeric
#' variable and any set of breaks.
#'
#' @param x A numeric vector.
#' @param breaks Numeric vector of break points (passed to `cut()`). Default
#'   reproduces the template's age classes.
#' @param labels Character vector of labels, one shorter than `breaks`.
#' @param right Passed to `cut()`; `FALSE` makes intervals left-closed
#'   (`[a, b)`), matching the template's convention.
#'
#' @return A factor of the same length as `x`.
#' @export
#'
#' @examples
#' discretize_numeric(c(25, 45, 60, 80))
discretize_numeric <- function(x,
                               breaks = c(-Inf, 40, 55, 70, Inf),
                               labels = c("<40", "40-54", "55-69", ">=70"),
                               right = FALSE) {
  cut(x, breaks = breaks, labels = labels, right = right)
}

#' Apply a log1p transformation, guarding against negative values
#'
#' Useful for strongly right-skewed distributions (biomarker concentrations,
#' counts). `log1p()` handles zeros gracefully (`log1p(0) == 0`).
#'
#' @param x A numeric vector.
#'
#' @return `log1p(x)`, or `x` unchanged with a warning if negative values are
#'   present.
#' @export
log_transform <- function(x) {
  if (any(x < 0, na.rm = TRUE)) {
    warning("Negative values present: log1p() is not applicable as-is.")
    return(x)
  }
  log1p(x)
}
