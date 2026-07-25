# ==============================================================================
# R/outliers.R
# ------------------------------------------------------------------------------
# Outlier detection, extracted from section 09 of
# templates/analyse_donnees_template.R.
#
# SCIENTIFIC WARNING kept from the template: an extreme value is NOT
# necessarily an error. In biology and medicine it can be the most
# interesting observation in the dataset. Only remove a value when it is
# physiologically impossible or a documented data-entry error.
# ==============================================================================

#' Detect outliers in every numeric column of a data frame
#'
#' @param df A data frame.
#' @param method One of:
#'   * `"iqr"` — Tukey's rule: outside `[Q1 - k*IQR, Q3 + k*IQR]`.
#'   * `"zscore"` — `|z| > 3`, assumes an approximately normal distribution.
#'   * `"robust"` — MAD-based robust z-score (`|z| > 3.5`), insensitive to
#'     extreme values.
#' @param threshold Multiplier `k` used by the `"iqr"` method.
#'
#' @return A data frame with one row per numeric variable: `variable`,
#'   `methode`, `n_outliers`, `pct_outliers`, `min`, `max`; sorted by
#'   decreasing outlier count.
#' @export
#'
#' @examples
#' detect_outliers(mtcars, method = "iqr")
detect_outliers <- function(df, method = "iqr", threshold = 1.5) {
  num_vars <- names(df)[vapply(df, is.numeric, logical(1))]
  if (length(num_vars) == 0) return(data.frame())

  res <- do.call(rbind, lapply(num_vars, function(v) {
    x <- df[[v]]
    flag <- switch(
      method,
      "iqr" = {
        q <- stats::quantile(x, c(.25, .75), na.rm = TRUE)
        iqr <- q[2] - q[1]
        x < (q[1] - threshold * iqr) | x > (q[2] + threshold * iqr)
      },
      "zscore" = {
        abs((x - mean(x, na.rm = TRUE)) / stats::sd(x, na.rm = TRUE)) > 3
      },
      "robust" = {
        med <- stats::median(x, na.rm = TRUE)
        mad <- stats::mad(x, na.rm = TRUE)
        if (mad == 0) rep(FALSE, length(x)) else abs((x - med) / mad) > 3.5
      },
      rep(FALSE, length(x))
    )
    flag[is.na(flag)] <- FALSE
    data.frame(variable = v, methode = method,
               n_outliers = sum(flag),
               pct_outliers = round(mean(flag) * 100, 2),
               min = round(min(x, na.rm = TRUE), 2),
               max = round(max(x, na.rm = TRUE), 2),
               row.names = NULL)
  }))
  res[order(-res$n_outliers), ]
}

#' Winsorise a numeric vector
#'
#' Caps extreme values at the given percentiles instead of removing them,
#' preserving sample size. Preferred over deletion when extreme values are
#' plausible but disproportionately influential.
#'
#' @param x A numeric vector.
#' @param p Tail proportion to cap on each side (default `0.01`, i.e. 1st and
#'   99th percentiles).
#'
#' @return `x` with values outside `[p, 1-p]` clipped to the corresponding
#'   quantiles.
#' @export
#'
#' @examples
#' winsorize(c(1, 2, 3, 4, 1000))
winsorize <- function(x, p = 0.01) {
  q <- stats::quantile(x, c(p, 1 - p), na.rm = TRUE)
  pmin(pmax(x, q[1]), q[2])
}
