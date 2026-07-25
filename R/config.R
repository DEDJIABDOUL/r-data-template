# ==============================================================================
# R/config.R
# ------------------------------------------------------------------------------
# Centralised default configuration, mirroring section 01 ("CONFIGURATION DU
# PROJET") of templates/analyse_donnees_template.R.
#
# The single-file template declares these as global constants so a whole
# project can be edited in one place. Here the same defaults are exposed as
# a function so scripts using the R/ modules (examples/, vignettes/) can grab
# a starting configuration and override only what they need, without
# polluting the global environment of the calling script.
# ==============================================================================

#' Default project configuration
#'
#' Returns the same default values documented in section 01 of the main
#' template, as a named list. Override individual elements as needed, e.g.
#' `cfg <- modifyList(default_config(), list(SEED = 42, ALPHA = 0.01))`.
#'
#' @return A named list of configuration defaults.
#' @export
#'
#' @examples
#' cfg <- default_config()
#' cfg$SEED
default_config <- function() {
  list(
    PROJECT_NAME    = "Mon_Projet",
    PROJECT_AUTHOR  = "Prenom NOM",
    DATA_TYPE       = "generic",      # medical | clinical | biological | genomic | omics | experimental | generic
    DATA_SOURCE     = "demo",         # csv | excel | sql | rds | demo
    DATA_FILE       = "data/raw/dataset.csv",
    EXCEL_SHEET     = 1,
    CSV_SEP         = ",",
    CSV_DEC         = ".",
    NA_STRINGS      = c("", "NA", "N/A", "?", "-", "999", "missing"),
    TARGET_VARIABLE = NULL,
    GROUP_VARIABLE  = NULL,
    ID_VARIABLE     = NULL,
    TIME_VARIABLE   = NULL,
    EVENT_VARIABLE  = NULL,
    EXCLUDE_FROM_MODEL = character(0),
    PROBLEM_TYPE    = "classification",  # classification | regression | none
    ML_METHOD       = "logistic",        # logistic | linear | random_forest | svm | knn | xgboost
    TRAIN_RATIO     = 0.80,
    CV_FOLDS        = 5,
    CV_REPEATS      = 1,
    CLASS_THRESHOLD = 0.50,
    ALPHA           = 0.05,
    P_ADJUST_METHOD = "BH",
    NORMALITY_TEST  = TRUE,
    PAIRED_TESTS    = FALSE,
    OUTPUT_DIR      = "results",
    FIG_WIDTH       = 9,
    FIG_HEIGHT      = 6,
    FIG_DPI         = 300,
    FIG_FORMAT      = "png",
    SAVE_FIGURES    = TRUE,
    SAVE_TABLES     = TRUE,
    SEED            = 123,
    AUTO_INSTALL    = TRUE,
    CRAN_MIRROR     = "https://cloud.r-project.org",
    VERBOSE         = TRUE
  )
}

#' Colour-blind-friendly project palette
#'
#' The 8-colour Okabe-Ito-style palette used throughout the template's plots.
#'
#' @return A character vector of 8 hex colours.
#' @export
default_palette <- function() {
  c("#0072B2", "#D55E00", "#009E73", "#CC79A7",
    "#E69F00", "#56B4E9", "#F0E442", "#999999")
}

#' Unified ggplot2 theme used by every plotting function
#'
#' @param base_size Base font size, in points.
#'
#' @return A `ggplot2::theme()` object.
#' @export
theme_projet <- function(base_size = 12) {
  ggplot2::theme_minimal(base_size = base_size) +
    ggplot2::theme(
      plot.title      = ggplot2::element_text(face = "bold", size = base_size * 1.25),
      plot.subtitle   = ggplot2::element_text(colour = "grey35"),
      plot.caption    = ggplot2::element_text(colour = "grey45", size = base_size * 0.75),
      axis.title      = ggplot2::element_text(face = "bold"),
      legend.position = "bottom",
      panel.grid.minor = ggplot2::element_blank(),
      strip.text      = ggplot2::element_text(face = "bold")
    )
}
