# ==============================================================================
# R/utils.R
# ------------------------------------------------------------------------------
# Generic helper functions used across every other module in R/.
# Extracted and generalised from templates/analyse_donnees_template.R
# (section 03 "PARAMETRES GENERAUX ET FONCTIONS UTILITAIRES").
#
# Unlike the constants in the single-file template (which are hard-coded
# globals such as SEED, ALPHA, PALETTE), the functions here take explicit
# arguments with the same default values, so they can be reused safely from
# any script, example or test without relying on global state.
# ==============================================================================

#' Default value operator
#'
#' Returns `b` when `a` is `NULL` or has length zero, otherwise returns `a`.
#' Used throughout the package to write defensive, concise code.
#'
#' @param a Value to test.
#' @param b Fallback value used when `a` is `NULL`/empty.
#'
#' @return `a` or `b`.
#' @export
#'
#' @examples
#' NULL %||% "default"
#' "value" %||% "default"
`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a

#' Check that a column exists in a data frame
#'
#' @param df A data frame.
#' @param varname A single column name (or `NULL`).
#'
#' @return `TRUE` if `varname` is a non-null, length-1 string present in
#'   `names(df)`; `FALSE` otherwise.
#' @export
#'
#' @examples
#' check_var(mtcars, "mpg")
#' check_var(mtcars, "not_a_column")
#' check_var(mtcars, NULL)
check_var <- function(df, varname) {
  !is.null(varname) && length(varname) == 1 && varname %in% names(df)
}

#' Classify the columns of a data frame by statistical type
#'
#' Base of most of the automation in the template (EDA, statistical tests,
#' machine learning): every downstream function relies on knowing which
#' columns are numeric, categorical or temporal.
#'
#' @param df A data frame.
#' @param max_levels_factor Currently unused threshold kept for backward
#'   compatibility with the template; reserved for future refinement of the
#'   binary/numeric split.
#'
#' @return A list with elements `all`, `numeric`, `categorical`, `date` (
#'   character vectors of column names) and `table` (a summary data frame).
#' @export
#'
#' @examples
#' detect_var_types(mtcars)
detect_var_types <- function(df, max_levels_factor = 10) {
  types <- vapply(df, function(x) {
    if (inherits(x, c("Date", "POSIXct", "POSIXt")))       "date"
    else if (is.factor(x) || is.character(x) || is.logical(x)) "categorical"
    else if (is.numeric(x) && length(unique(stats::na.omit(x))) <= 2) "binary_numeric"
    else if (is.numeric(x))                                 "numeric"
    else                                                    "other"
  }, character(1))

  list(
    all         = names(df),
    numeric     = names(types)[types == "numeric"],
    categorical = names(types)[types %in% c("categorical", "binary_numeric")],
    date        = names(types)[types == "date"],
    table       = data.frame(variable = names(types), type = unname(types),
                             row.names = NULL)
  )
}

#' Create the standard output directory tree for a project
#'
#' Manages the *output* side only (`output_dir` and its subfolders). Input
#' data lives under `data/raw` and `data/processed` at the repository root
#' (see [`data/README.md`](../data/README.md)) — a deliberately separate,
#' fixed location that this function does not create, so that calling it
#' with a scratch/test `output_dir` never has the side effect of creating
#' directories elsewhere on disk.
#'
#' @param output_dir Root results directory (default `"results"`).
#' @param create Logical; create the directories on disk. Default `TRUE`.
#'
#' @return A named list of paths: `root`, `tables`, `figures`, `models`,
#'   `predictions`, `reports`, `checkpoints` (the latter for use with
#'   [run_step()]).
#' @export
create_project_dirs <- function(output_dir = "results", create = TRUE) {
  dirs <- list(
    root        = output_dir,
    tables      = file.path(output_dir, "tables"),
    figures     = file.path(output_dir, "figures"),
    models      = file.path(output_dir, "models"),
    predictions = file.path(output_dir, "predictions"),
    reports     = file.path(output_dir, "reports"),
    checkpoints = file.path(output_dir, "checkpoints")
  )
  if (isTRUE(create)) {
    invisible(lapply(dirs, dir.create, recursive = TRUE, showWarnings = FALSE))
  }
  dirs
}

#' Write a timestamped message to the console and/or a log file
#'
#' @param ... Character fragments concatenated into the log message.
#' @param log_file Path to append the message to. If `NULL`, only prints.
#' @param verbose Print the message to the console. Default `TRUE`.
#'
#' @return The formatted message, invisibly.
#' @export
log_msg <- function(..., log_file = NULL, verbose = TRUE) {
  msg <- paste0("[", format(Sys.time(), "%H:%M:%S"), "] ", paste0(..., collapse = ""))
  if (isTRUE(verbose)) message(msg)
  if (!is.null(log_file)) cat(msg, "\n", file = log_file, append = TRUE)
  invisible(msg)
}

#' Print a formatted section banner
#'
#' @param titre Section title.
#' @param log_file Optional log file to also record the section header to.
#'
#' @return The title, invisibly.
#' @export
section <- function(titre, log_file = NULL) {
  bar <- strrep("=", 78)
  cat("\n", bar, "\n", toupper(titre), "\n", bar, "\n", sep = "")
  log_msg("SECTION : ", titre, log_file = log_file)
  invisible(titre)
}

#' Format p-values for display
#'
#' @param p Numeric vector of p-values.
#' @param digits Number of decimal digits (default 3).
#'
#' @return A character vector; values below 0.001 are shown as `"<0.001"`.
#' @export
#'
#' @examples
#' format_p(c(0.04231, 0.0002, NA))
format_p <- function(p, digits = 3) {
  ifelse(is.na(p), NA_character_,
         ifelse(p < 0.001, "<0.001", formatC(p, format = "f", digits = digits)))
}

#' Convert p-values to significance stars
#'
#' @param p Numeric vector of p-values.
#'
#' @return A factor with levels `"***"`, `"**"`, `"*"`, `"ns"`.
#' @export
#'
#' @examples
#' signif_stars(c(0.0005, 0.02, 0.2))
signif_stars <- function(p) {
  cut(p, breaks = c(-Inf, 0.001, 0.01, 0.05, Inf),
      labels = c("***", "**", "*", "ns"), right = TRUE)
}

#' Print a data frame as a clean, aligned console table
#'
#' Base R's `print.data.frame()` is already usable, but numeric columns
#' with mixed decimal-digit counts (`0.001`, `1.6`, `12`) don't line up, and
#' row names print by default. Uses `knitr::kable(format = "simple")` when
#' `knitr` is installed — a plain-text table layout designed for
#' terminal/console output (unlike `kable()`'s *default* format, which
#' produces Markdown pipe syntax meant for a rendered document, not a
#' console) — with numeric columns aligned and rounded to `digits`. Falls
#' back to `print(x, row.names = FALSE)` when `knitr` isn't installed, so
#' every caller stays usable without a hard dependency (`knitr` is already
#' pulled in incidentally to build `vignettes/introduction.Rmd`, but is now
#' declared explicitly under `package_groups()$reporting`).
#'
#' @param x A data frame (or an object coercible to one).
#' @param digits Number of decimal digits for numeric columns.
#'
#' @return `x`, invisibly.
#' @export
#'
#' @examples
#' print_table(mtcars[1:5, 1:4])
print_table <- function(x, digits = 4) {
  x <- as.data.frame(x)
  if (has_pkg("knitr")) {
    print(knitr::kable(x, format = "simple", digits = digits, row.names = FALSE))
  } else {
    print(x, row.names = FALSE, digits = digits)
  }
  invisible(x)
}
