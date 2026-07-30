# ==============================================================================
# R/quality_control.R
# ------------------------------------------------------------------------------
# Structural quality checks, extracted from section 06 of
# templates/analyse_donnees_template.R. Run BEFORE cleaning, to detect
# problems rather than silently fix them.
# ==============================================================================

#' Run structural quality-control checks on a raw dataset
#'
#' Detects duplicated rows, constant/near-constant columns, missing values,
#' rare factor levels and out-of-range numeric values.
#'
#' @param df A data frame (typically the raw, unmodified import).
#' @param near_zero_var_threshold Proportion of the most frequent value above
#'   which a column is flagged `"QUASI CONSTANTE"` (default `0.95`).
#' @param rare_level_threshold Proportion below which a factor level is
#'   flagged as rare (default `0.01`).
#' @param bounds A named list of `c(min, max)` plausible ranges for numeric
#'   variables, e.g. `list(age = c(0, 120))`. Variables not listed are not
#'   checked for implausible values. Defaults to `NULL` (no bounds checked).
#'
#' @return A list with data frames `doublons` (duplicates), `constantes`
#'   (constant/near-constant columns), `manquants` (missing values),
#'   `modalites_rares` (rare factor levels), `valeurs_impossibles`
#'   (out-of-bounds numeric values).
#' @export
#'
#' @examples
#' quality_control(mtcars, bounds = list(mpg = c(5, 40)))
quality_control <- function(df, near_zero_var_threshold = 0.95,
                            rare_level_threshold = 0.01, bounds = NULL) {

  # 1) Duplicates ---------------------------------------------------------------
  doublons <- data.frame(
    indicateur = c("Duplicated rows", "Percentage"),
    valeur     = c(sum(duplicated(df)),
                   round(mean(duplicated(df)) * 100, 2))
  )

  # 2) Constant / near-constant columns ------------------------------------------
  freq_max <- vapply(df, function(x) {
    x <- x[!is.na(x)]
    if (length(x) == 0) return(1)
    max(table(x)) / length(x)
  }, numeric(1))

  constantes <- data.frame(
    variable        = names(df),
    freq_modalite_max = round(freq_max, 4),
    statut = ifelse(freq_max == 1, "CONSTANTE",
                    ifelse(freq_max >= near_zero_var_threshold,
                           "QUASI CONSTANTE", "OK")),
    row.names = NULL
  )

  # 3) Missing values -------------------------------------------------------------
  manquants <- data.frame(
    variable      = names(df),
    n_manquants   = vapply(df, function(x) sum(is.na(x)), integer(1)),
    pct_manquants = round(vapply(df, function(x) mean(is.na(x)), numeric(1)) * 100, 2),
    row.names     = NULL
  )
  manquants <- manquants[order(-manquants$pct_manquants), ]

  # 4) Rare factor levels ----------------------------------------------------------
  cat_cols <- names(df)[vapply(df, function(x) is.factor(x) || is.character(x), logical(1))]
  rares <- do.call(rbind, lapply(cat_cols, function(v) {
    tb <- prop.table(table(df[[v]]))
    tb <- tb[tb < rare_level_threshold]
    if (length(tb) == 0) return(NULL)
    data.frame(variable = v, modalite = names(tb),
               proportion = round(as.numeric(tb), 4), row.names = NULL)
  }))
  if (is.null(rares)) rares <- data.frame(variable = character(0),
                                          modalite = character(0),
                                          proportion = numeric(0))

  # 5) Implausible values -----------------------------------------------------------
  impossibles <- if (!is.null(bounds)) {
    do.call(rbind, lapply(names(bounds), function(v) {
      if (!v %in% names(df) || !is.numeric(df[[v]])) return(NULL)
      hors <- sum(df[[v]] < bounds[[v]][1] | df[[v]] > bounds[[v]][2], na.rm = TRUE)
      data.frame(variable = v, borne_min = bounds[[v]][1], borne_max = bounds[[v]][2],
                 n_hors_bornes = hors, row.names = NULL)
    }))
  } else {
    NULL
  }
  if (is.null(impossibles)) impossibles <- data.frame()

  list(doublons = doublons, constantes = constantes, manquants = manquants,
       modalites_rares = rares, valeurs_impossibles = impossibles)
}
