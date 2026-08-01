# ==============================================================================
# R/statistics.R
# ------------------------------------------------------------------------------
# Descriptive statistics and adaptive statistical testing, extracted from
# sections 12, 14 and 15 of templates/analyse_donnees_template.R.
#
# DECISION TREE (kept from the template):
#   Numeric ~ 2 groups
#     normal + equal variances     -> Student's t-test
#     normal + unequal variances   -> Welch's t-test
#     not normal                   -> Mann-Whitney (Wilcoxon)
#   Numeric ~ 3+ groups
#     normal        -> ANOVA (+ Tukey post-hoc)
#     not normal     -> Kruskal-Wallis (+ Dunn post-hoc)
#   Categorical ~ categorical
#     all expected counts >= 5     -> Chi-squared test
#     any expected count < 5       -> Fisher's exact test
#
# WARNING: this decision tree automates the standard case. The final choice
# of test still depends on the study design (independence of observations,
# repeated measures, stratification, censoring...). Automation does not
# replace statistical reasoning.
# ==============================================================================

#' Descriptive statistics for numeric variables
#'
#' Produces the classic "Table 1" central-tendency/dispersion summary,
#' optionally split by a grouping variable.
#'
#' @param df A data frame.
#' @param vars Character vector of numeric column names. Defaults to all
#'   numeric columns.
#' @param by Optional grouping column name.
#' @param digits Rounding precision.
#'
#' @return A data frame with one row per variable (per group, if `by` is
#'   given): `n`, `moyenne`, `ecart_type`, `variance`, `min`, `q1`,
#'   `mediane`, `q3`, `max`, `iqr`, `cv_pct`, `sem`.
#' @export
describe_numeric <- function(df, vars = NULL, by = NULL, digits = 2) {
  vars <- vars %||% names(df)[vapply(df, is.numeric, logical(1))]
  vars <- intersect(vars, names(df))
  if (length(vars) == 0) return(data.frame())

  stat_bloc <- function(x, label) {
    x <- x[!is.na(x)]
    if (length(x) == 0) return(NULL)
    data.frame(
      groupe   = label, n = length(x),
      moyenne  = round(mean(x), digits), ecart_type = round(stats::sd(x), digits),
      variance = round(stats::var(x), digits), min = round(min(x), digits),
      q1       = round(stats::quantile(x, .25), digits), mediane = round(stats::median(x), digits),
      q3       = round(stats::quantile(x, .75), digits), max = round(max(x), digits),
      iqr      = round(stats::IQR(x), digits),
      # The coefficient of variation is only meaningful for ratio-scale,
      # strictly positive quantities (e.g. age, cholesterol): with a mean at
      # or below zero (deltas, log-ratios, change scores -- common in
      # biology) the ratio is either undefined or sign-flipped nonsense
      # (e.g. -374%) that would otherwise be printed in every Table 1 with
      # no indication anything is wrong. NA makes the inapplicability
      # explicit instead.
      cv_pct   = if (mean(x) > 0) round(stats::sd(x) / mean(x) * 100, 1) else NA_real_,
      sem      = round(stats::sd(x) / sqrt(length(x)), digits),
      row.names = NULL
    )
  }

  do.call(rbind, lapply(vars, function(v) {
    if (!is.null(by) && check_var(df, by)) {
      sp <- split(df[[v]], droplevels(as.factor(df[[by]])))
      res <- do.call(rbind, lapply(names(sp), function(g) stat_bloc(sp[[g]], g)))
    } else {
      res <- stat_bloc(df[[v]], "Total")
    }
    if (is.null(res)) return(NULL)
    cbind(variable = v, res)
  }))
}

#' Descriptive statistics for categorical variables
#'
#' @param df A data frame.
#' @param vars Character vector of categorical column names. Defaults to all
#'   factor/character columns.
#' @param by Optional grouping column name.
#' @param digits Rounding precision for percentages.
#'
#' @return A data frame with `variable`, `modalite`, `groupe`, `effectif`,
#'   `pourcentage`.
#' @export
describe_categorical <- function(df, vars = NULL, by = NULL, digits = 2) {
  vars <- vars %||% names(df)[vapply(df, function(x) is.factor(x) || is.character(x), logical(1))]
  vars <- intersect(vars, names(df))
  if (length(vars) == 0) return(data.frame())

  do.call(rbind, lapply(vars, function(v) {
    if (!is.null(by) && check_var(df, by) && v != by) {
      tb  <- table(df[[v]], df[[by]])
      pct <- round(prop.table(tb, margin = 2) * 100, digits)
      out <- as.data.frame(tb)
      names(out) <- c("modalite", "groupe", "effectif")
      out$pourcentage <- as.data.frame(pct)$Freq
    } else {
      tb  <- table(df[[v]])
      out <- as.data.frame(tb)
      names(out) <- c("modalite", "effectif")
      out$groupe <- "Total"
      out$pourcentage <- round(as.numeric(prop.table(tb)) * 100, digits)
      out <- out[, c("modalite", "groupe", "effectif", "pourcentage")]
    }
    cbind(variable = v, out)
  }))
}

#' Test whether a numeric vector is approximately normally distributed
#'
#' Shapiro-Wilk is only valid for `3 <= n <= 5000`. A constant vector (zero
#' variance) is a distinct case from "not normal": there is nothing to test,
#' so it also returns `NA` rather than being routed through
#' `stats::shapiro.test()`, which errors on constant input ("all 'x' values
#' are identical") instead of returning a p-value. A single unguarded call
#' to `shapiro.test()` on a zero-variance group used to crash the entire
#' batch of tests in [run_statistical_tests()] — see
#' `tests/testthat/test-statistics.R` for the regression test. The
#' `tryCatch()` is defense in depth for any other pathological input
#' `shapiro.test()` might reject.
#'
#' @param x A numeric vector.
#' @param alpha Significance threshold.
#'
#' @return `TRUE` if normality is not rejected, `FALSE` if rejected, `NA` if
#'   the test could not be applied (too few/many observations, or a constant
#'   vector).
#' @export
check_normality <- function(x, alpha = 0.05) {
  x <- x[!is.na(x)]
  if (length(x) < 3 || length(x) > 5000) return(NA)
  if (stats::sd(x) == 0) return(NA)
  tryCatch(stats::shapiro.test(x)$p.value > alpha, error = function(e) NA)
}

#' Test for equal variances between two (or more) groups
#'
#' Uses Levene's test (`car::leveneTest()`) when the `car` package is
#' available, otherwise falls back to Bartlett's test.
#'
#' @param x Numeric vector.
#' @param g Grouping vector/factor.
#' @param alpha Significance threshold.
#'
#' @return `TRUE` if variances are not significantly different.
#' @export
check_variance_equality <- function(x, g, alpha = 0.05) {
  tryCatch({
    if (has_pkg("car")) {
      car::leveneTest(x ~ as.factor(g))$`Pr(>F)`[1] > alpha
    } else {
      stats::bartlett.test(x, as.factor(g))$p.value > alpha
    }
  }, error = function(e) NA)
}

#' Decide whether groups should be treated as normal for test selection
#'
#' Internal helper for [test_numeric_by_group()]. `check_normality()` alone
#' collapses three distinct situations into a single `NA`: a constant
#' (zero-variance) group, for which normality is undefined rather than
#' rejected; a group too large for Shapiro-Wilk (`n > 5000`), for which the
#' Central Limit Theorem is the standard justification for a parametric test
#' instead of defaulting to non-parametric only because the test doesn't
#' apply at that sample size; and the ordinary case where Shapiro-Wilk
#' actually ran. This makes the automated decision explicit via `note`
#' instead of silently picking a branch.
#'
#' @param x_by_group A list of numeric vectors, one per group (as returned by
#'   `split()`).
#' @param alpha Significance threshold forwarded to [check_normality()].
#' @param large_n_parametric If `TRUE` (default), a group with more than
#'   5000 observations is assumed normal (Central Limit Theorem) rather than
#'   falling back to a non-parametric test solely because Shapiro-Wilk is
#'   inapplicable at that sample size.
#'
#' @return A list with `normal` (logical) and `note` (character, `NA` when
#'   nothing noteworthy happened).
#' @keywords internal
.assess_normality_by_group <- function(x_by_group, alpha = 0.05, large_n_parametric = TRUE) {
  n_per_group  <- vapply(x_by_group, length, integer(1))
  sd_per_group <- vapply(x_by_group, stats::sd, numeric(1))
  constant_groups <- names(x_by_group)[!is.na(sd_per_group) & sd_per_group == 0]
  large_groups    <- names(x_by_group)[n_per_group > 5000]

  if (length(constant_groups) > 0) {
    return(list(
      normal = FALSE,
      note = paste0("Zero variance in group(s): ", paste(constant_groups, collapse = ", "),
                    " -> normality untestable, non-parametric test used as a precaution.")))
  }
  if (length(large_groups) > 0) {
    if (isTRUE(large_n_parametric)) {
      return(list(
        normal = TRUE,
        note = paste0("n > 5000 in group(s): ", paste(large_groups, collapse = ", "),
                      " -> Shapiro-Wilk not applicable; normality assumed via the ",
                      "Central Limit Theorem (large_n_parametric = TRUE).")))
    }
    return(list(
      normal = FALSE,
      note = paste0("n > 5000 in group(s): ", paste(large_groups, collapse = ", "),
                    " -> Shapiro-Wilk not applicable; non-parametric test used by ",
                    "default (large_n_parametric = FALSE).")))
  }
  list(normal = all(vapply(x_by_group, function(z) isTRUE(check_normality(z, alpha)), logical(1))),
       note = NA_character_)
}

#' Compare a numeric variable across the levels of a grouping variable
#'
#' Automatically selects Student's t-test, Welch's t-test, Mann-Whitney,
#' ANOVA or Kruskal-Wallis based on normality and variance-equality checks,
#' and reports an appropriate effect size (Cohen's d or eta-squared).
#'
#' @param df A data frame.
#' @param num_var Name of the numeric column.
#' @param group_var Name of the grouping column.
#' @param paired Use paired tests (t-test/Wilcoxon signed-rank).
#' @param alpha Significance threshold.
#' @param normality_test Perform the normality check; if `FALSE`, data is
#'   assumed normal.
#' @param large_n_parametric See [.assess_normality_by_group()]. Default
#'   `TRUE`: a group larger than 5000 observations (where Shapiro-Wilk no
#'   longer applies) is assumed normal via the Central Limit Theorem rather
#'   than silently defaulting to a non-parametric test.
#'
#' @return A one-row data frame of test results, or `NULL` if the test could
#'   not be run (e.g. fewer than 2 groups). Includes a `note` column
#'   explaining any non-obvious automated decision (`NA` when nothing
#'   noteworthy happened).
#' @export
test_numeric_by_group <- function(df, num_var, group_var, paired = FALSE,
                                  alpha = 0.05, normality_test = TRUE,
                                  large_n_parametric = TRUE) {
  d <- df[!is.na(df[[num_var]]) & !is.na(df[[group_var]]), ]
  g <- droplevels(as.factor(d[[group_var]]))
  x <- d[[num_var]]
  k <- nlevels(g)
  if (k < 2) return(NULL)

  normal_info <- if (normality_test) {
    .assess_normality_by_group(split(x, g), alpha, large_n_parametric)
  } else {
    list(normal = TRUE, note = NA_character_)
  }
  normal <- normal_info$normal
  var_eq <- if (k == 2) isTRUE(check_variance_equality(x, g, alpha)) else NA

  res <- tryCatch({
    if (k == 2) {
      # NOTE: as of R >= 4.6, t.test.formula()/wilcox.test.formula() error out
      # ("cannot use 'paired' in formula method") whenever `paired` is passed
      # explicitly to the `x ~ g` formula interface, even when paired = FALSE.
      # We therefore split by group and call the x/y vector form instead,
      # which has always supported `paired` and works identically across R
      # versions.
      sp <- split(x, g)
      if (normal) {
        tt <- stats::t.test(x = sp[[1]], y = sp[[2]], var.equal = isTRUE(var_eq), paired = paired)
        list(test = if (isTRUE(var_eq)) "Student t-test" else "Welch t-test",
             stat = unname(tt$statistic), p = tt$p.value,
             ic_bas = tt$conf.int[1], ic_haut = tt$conf.int[2])
      } else {
        wt <- stats::wilcox.test(x = sp[[1]], y = sp[[2]], paired = paired,
                                 conf.int = TRUE, exact = FALSE)
        list(test = "Mann-Whitney", stat = unname(wt$statistic), p = wt$p.value,
             ic_bas = wt$conf.int[1], ic_haut = wt$conf.int[2])
      }
    } else {
      if (normal) {
        av <- summary(stats::aov(x ~ g))[[1]]
        list(test = "ANOVA", stat = av$`F value`[1], p = av$`Pr(>F)`[1], ic_bas = NA, ic_haut = NA)
      } else {
        kt <- stats::kruskal.test(x ~ g)
        list(test = "Kruskal-Wallis", stat = unname(kt$statistic), p = kt$p.value,
             ic_bas = NA, ic_haut = NA)
      }
    }
  }, error = function(e) NULL)
  if (is.null(res)) return(NULL)

  effet <- tryCatch({
    if (k == 2) {
      m <- tapply(x, g, mean)
      s <- tapply(x, g, stats::sd)
      n <- tapply(x, g, length)
      sp <- sqrt(((n[1] - 1) * s[1]^2 + (n[2] - 1) * s[2]^2) / (n[1] + n[2] - 2))
      unname((m[2] - m[1]) / sp)
    } else {
      av <- stats::aov(x ~ g)
      ss <- summary(av)[[1]]$`Sum Sq`
      ss[1] / sum(ss)
    }
  }, error = function(e) NA_real_)

  data.frame(
    variable = num_var, groupe = group_var, n = length(x), k_groupes = k,
    normalite = normal, var_egales = var_eq, test = res$test,
    statistique = round(res$stat, 4), p_value = res$p,
    ic_95_bas = round(res$ic_bas, 4), ic_95_haut = round(res$ic_haut, 4),
    taille_effet = round(effet, 4),
    mesure_effet = if (k == 2) "Cohen's d" else "eta squared",
    note = normal_info$note,
    row.names = NULL
  )
}

#' Test the association between two categorical variables
#'
#' Uses a Chi-squared test of independence when all expected counts are
#' >= 5, otherwise Fisher's exact test. Reports Cramer's V as the effect
#' size.
#'
#' Cramer's V is always computed from the *uncorrected* chi-squared
#' statistic (`correct = FALSE`), independently of whichever test
#' (`chi2_ok`) was actually used for the reported p-value: Yates' continuity
#' correction is a p-value-specific adjustment for the chi-squared
#' *distribution* approximation, not part of the standard effect-size
#' formula (this mirrors common implementations such as
#' `rcompanion::cramerV()`). When expected counts are too small for the
#' chi-squared approximation and Fisher's exact test is used instead, V is
#' still reported (there is no standardised small-sample analogue in base
#' R) but flagged via `note`, since it remains an asymptotic approximation
#' precisely in the regime where it is least reliable.
#'
#' @param df A data frame.
#' @param var,group_var Names of the two categorical columns.
#'
#' @return A one-row data frame of test results, or `NULL` if the
#'   contingency table is degenerate. Includes a `note` column, `NA` unless
#'   Cramer's V should be interpreted with caution (see Details).
#' @export
test_categorical_association <- function(df, var, group_var) {
  tb <- table(df[[var]], df[[group_var]])
  if (any(dim(tb) < 2)) return(NULL)

  attendus <- suppressWarnings(stats::chisq.test(tb)$expected)
  chi2_ok  <- all(attendus >= 5)

  res <- tryCatch({
    if (chi2_ok) {
      ct <- stats::chisq.test(tb)
      list(test = "Chi-squared", stat = unname(ct$statistic), p = ct$p.value)
    } else {
      ft <- stats::fisher.test(tb, simulate.p.value = (prod(dim(tb)) > 20), B = 10000)
      list(test = "Fisher's exact", stat = NA_real_, p = ft$p.value)
    }
  }, error = function(e) NULL)
  if (is.null(res)) return(NULL)

  n <- sum(tb)
  # Uncorrected chi-squared statistic, used purely as the input to the V
  # formula -- see Details above for why this is independent of `chi2_ok`.
  chi2 <- suppressWarnings(stats::chisq.test(tb, correct = FALSE)$statistic)
  v_cramer <- sqrt(as.numeric(chi2) / (n * (min(dim(tb)) - 1)))

  data.frame(
    variable = var, groupe = group_var, n = n, test = res$test,
    statistique = round(res$stat, 4), p_value = res$p,
    ic_95_bas = NA, ic_95_haut = NA,
    taille_effet = round(v_cramer, 4), mesure_effet = "Cramer's V",
    note = if (chi2_ok) {
      NA_character_
    } else {
      "Expected counts < 5: Cramer's V is an asymptotic approximation, interpret with caution."
    },
    row.names = NULL
  )
}

#' Run [test_numeric_by_group()] / [test_categorical_association()] across
#' every variable and apply a multiple-testing correction
#'
#' @param df A data frame.
#' @param num_vars Character vector of numeric column names to test.
#' @param cat_vars Character vector of categorical column names to test.
#' @param group_var Name of the grouping column.
#' @param p_adjust_method Method forwarded to `stats::p.adjust()` (default
#'   `"BH"`, i.e. Benjamini-Hochberg FDR control — recommended when running
#'   many tests, as is typical in biology).
#' @param alpha Significance threshold applied to the adjusted p-value.
#' @param paired,normality_test,large_n_parametric See
#'   [test_numeric_by_group()].
#'
#' @return A data frame combining every test result, with added columns
#'   `p_ajustee`, `significatif`, `etoiles`; sorted by raw p-value. The
#'   `note` column (from [test_numeric_by_group()] /
#'   [test_categorical_association()]) surfaces any non-obvious automated
#'   decision — e.g. a zero-variance group, a sample too large for
#'   Shapiro-Wilk, or a Cramer's V computed under small expected counts —
#'   instead of leaving it silent.
#' @export
run_statistical_tests <- function(df, num_vars, cat_vars, group_var,
                                  p_adjust_method = "BH", alpha = 0.05,
                                  paired = FALSE, normality_test = TRUE,
                                  large_n_parametric = TRUE) {
  res_num <- do.call(rbind, lapply(num_vars, function(v) {
    test_numeric_by_group(df, v, group_var, paired, alpha, normality_test,
                          large_n_parametric)
  }))
  res_cat <- do.call(rbind, lapply(setdiff(cat_vars, group_var), function(v) {
    test_categorical_association(df, v, group_var)
  }))

  cols <- c("variable", "groupe", "n", "test", "statistique", "p_value",
            "ic_95_bas", "ic_95_haut", "taille_effet", "mesure_effet", "note")
  tests_results <- rbind(
    if (!is.null(res_num)) res_num[, cols] else NULL,
    if (!is.null(res_cat)) res_cat[, cols] else NULL
  )
  if (is.null(tests_results) || nrow(tests_results) == 0) return(tests_results)

  tests_results$p_ajustee    <- stats::p.adjust(tests_results$p_value, method = p_adjust_method)
  tests_results$p_value_f    <- format_p(tests_results$p_value)
  tests_results$p_ajustee_f  <- format_p(tests_results$p_ajustee)
  tests_results$significatif <- ifelse(tests_results$p_ajustee < alpha, "Oui", "Non")
  tests_results$etoiles      <- as.character(signif_stars(tests_results$p_ajustee))
  tests_results[order(tests_results$p_value), ]
}

#' Pairwise correlation p-value matrix
#'
#' @param df A data frame of numeric columns.
#' @param method Correlation method: `"pearson"` or `"spearman"`.
#'
#' @return A square numeric matrix of p-values, same dimnames as `df`.
#' @export
cor_pvalues <- function(df, method = "spearman") {
  n <- ncol(df)
  p <- matrix(NA, n, n, dimnames = list(names(df), names(df)))
  for (i in seq_len(n)) for (j in seq_len(n)) {
    if (i == j) {
      p[i, j] <- 0
      next
    }
    p[i, j] <- tryCatch(
      stats::cor.test(df[[i]], df[[j]], method = method, exact = FALSE)$p.value,
      error = function(e) NA_real_)
  }
  p
}
