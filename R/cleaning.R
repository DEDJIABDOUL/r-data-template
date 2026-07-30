# ==============================================================================
# R/cleaning.R
# ------------------------------------------------------------------------------
# Column-name standardisation, type conversion and safe factor recoding,
# extracted from section 07 of templates/analyse_donnees_template.R.
#
# Transformation chain used throughout the project:
#   data_raw  ->  data_clean  ->  data_trans  ->  data_final
#   (raw)         (cleaned)       (transformed)   (analysis-ready)
# ==============================================================================

#' Explicitly convert column types
#'
#' A dataset read from CSV/Excel often has qualitative variables coded as
#' `0`/`1`/`2` and misread as numeric. Leaving them numeric silently breaks
#' every downstream statistical test and model, so type conversion must be
#' explicit rather than inferred.
#'
#' @param df A data frame.
#' @param factors Character vector of column names to convert to factors.
#' @param numerics Character vector of column names to convert to numeric.
#' @param dates Character vector of column names to convert to `Date`.
#' @param date_format Format string used by `as.Date()` for the `dates`
#'   columns.
#'
#' @return `df` with the requested columns converted.
#' @export
#'
#' @examples
#' df <- data.frame(sex = c("0", "1"), age = c("34", "51"))
#' str(convert_types(df, factors = "sex", numerics = "age"))
convert_types <- function(df, factors = NULL, numerics = NULL,
                          dates = NULL, date_format = "%Y-%m-%d") {
  for (v in intersect(factors,  names(df))) df[[v]] <- as.factor(df[[v]])
  for (v in intersect(numerics, names(df))) {
    df[[v]] <- suppressWarnings(as.numeric(as.character(df[[v]])))
  }
  for (v in intersect(dates,    names(df))) {
    df[[v]] <- as.Date(as.character(df[[v]]), format = date_format)
  }
  df
}

#' Recode factor levels safely, by explicit name mapping
#'
#' Safer than `levels(x) <- c(...)`, which silently reassigns levels in
#' whatever alphanumeric order they currently have and can invert groups
#' without any warning.
#'
#' @param x A vector (character, factor, or coercible to character).
#' @param mapping A named character vector, `c("old_value" = "new_label")`.
#'
#' @return A factor with old values replaced by their mapped labels; values
#'   not present in `mapping` are kept unchanged.
#' @export
#'
#' @examples
#' recode_safe(c("0", "1", "1"), c("0" = "Female", "1" = "Male"))
recode_safe <- function(x, mapping) {
  x <- as.character(x)
  idx <- x %in% names(mapping)
  x[idx] <- unname(mapping[x[idx]])
  factor(x, levels = unique(c(unname(mapping), setdiff(unique(x), unname(mapping)))))
}

#' Standard cleaning pipeline
#'
#' Applies, in order: column-name standardisation (`janitor::clean_names()`
#' when available), duplicate-row removal, whitespace trimming on character
#' columns, and explicit type conversion.
#'
#' @param df A raw data frame.
#' @param factors,numerics,dates See [convert_types()].
#' @param date_format See [convert_types()].
#' @param drop_constant Character vector of column names to drop (typically
#'   the constant columns identified by [quality_control()]).
#'
#' @return The cleaned data frame.
#' @export
clean_dataset <- function(df, factors = NULL, numerics = NULL, dates = NULL,
                          date_format = "%Y-%m-%d", drop_constant = NULL) {
  if (has_pkg("janitor")) df <- janitor::clean_names(df)

  df <- unique(df)

  cols_texte <- names(df)[vapply(df, is.character, logical(1))]
  for (v in cols_texte) {
    if (has_pkg("stringr")) {
      df[[v]] <- stringr::str_squish(df[[v]])
    } else {
      df[[v]] <- trimws(gsub("\\s+", " ", df[[v]]))
    }
  }

  df <- convert_types(df, factors, numerics, dates, date_format)

  if (!is.null(drop_constant)) {
    drop_constant <- intersect(drop_constant, names(df))
    if (length(drop_constant) > 0) df <- df[, setdiff(names(df), drop_constant), drop = FALSE]
  }
  df
}
