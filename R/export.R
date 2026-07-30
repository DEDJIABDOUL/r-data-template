# ==============================================================================
# R/export.R
# ------------------------------------------------------------------------------
# Result-saving helpers, extracted from sections 03, 23 and 25 of
# templates/analyse_donnees_template.R.
# ==============================================================================

#' Save a ggplot object to results/figures
#'
#' No-op (returns `NULL` invisibly) when `save = FALSE`, so plotting code can
#' call this unconditionally.
#'
#' @param plot A ggplot object.
#' @param name File name without extension.
#' @param dirs A directories list as returned by [create_project_dirs()].
#' @param width,height Figure size in inches.
#' @param dpi Resolution in dots per inch (300 = publication quality).
#' @param format File format (`"png"`, `"pdf"`, `"tiff"`, `"svg"`).
#' @param save Save the figure to disk. Default `TRUE`.
#'
#' @return The output file path, invisibly.
#' @export
save_plot <- function(plot, name, dirs, width = 9, height = 6, dpi = 300,
                      format = "png", save = TRUE) {
  if (!isTRUE(save)) return(invisible(NULL))
  file <- file.path(dirs$figures, paste0(name, ".", format))
  tryCatch({
    ggplot2::ggsave(file, plot = plot, width = width, height = height,
                    dpi = dpi, bg = "white")
  }, error = function(e) warning("Could not save figure ", name, ": ", e$message))
  invisible(file)
}

#' Save a table to results/tables as CSV
#'
#' @param x A data frame (or an object coercible to one).
#' @param name File name without extension.
#' @param dirs A directories list as returned by [create_project_dirs()].
#' @param save Save the table to disk. Default `TRUE`.
#'
#' @return The output file path, invisibly.
#' @export
save_table <- function(x, name, dirs, save = TRUE) {
  if (!isTRUE(save)) return(invisible(NULL))
  file <- file.path(dirs$tables, paste0(name, ".csv"))
  tryCatch({
    utils::write.csv(as.data.frame(x), file, row.names = FALSE, fileEncoding = "UTF-8")
  }, error = function(e) warning("Could not save table ", name, ": ", e$message))
  invisible(file)
}

#' Export a ggplot figure in three publication formats
#'
#' Common journal requirements: >= 300 dpi (600 dpi for greyscale figures),
#' vector formats preferred, standard column widths (85mm single column,
#' 170mm double column).
#'
#' @param plot A ggplot object.
#' @param name File name without extension.
#' @param dirs A directories list as returned by [create_project_dirs()].
#' @param width_mm,height_mm Figure size in millimetres.
#'
#' @return Invisibly, the three output file paths.
#' @export
export_figure_publication <- function(plot, name, dirs, width_mm = 170, height_mm = 120) {
  paths <- character(0)
  for (fmt in c("png", "pdf", "tiff")) {
    file <- file.path(dirs$figures, paste0(name, ".", fmt))
    tryCatch({
      ggplot2::ggsave(
        filename = file, plot = plot, width = width_mm, height = height_mm,
        units = "mm", dpi = 600, bg = "white",
        device = if (fmt == "tiff") grDevices::tiff else fmt)
      paths <- c(paths, file)
    }, error = function(e) warning("Export ", fmt, " failed: ", e$message))
  }
  invisible(paths)
}

#' Generate a plain-text summary report of an analysis session
#'
#' Redirects console-style output to a text file using `sink()`. Mirrors
#' section 25 of the main template ("RAPPORT FINAL"); accepts the key
#' objects as explicit arguments instead of scanning the global environment,
#' so it can be reused from any script.
#'
#' @param file Output file path.
#' @param project_name,project_author,data_type,data_source,seed Metadata
#'   included in the report header.
#' @param data_raw,data_final Data frames before/after processing.
#' @param tests_results Optional data frame of statistical test results (as
#'   produced by [test_numeric_by_group()] / [test_categorical_association()]).
#' @param metrics Optional data frame of model performance metrics.
#'
#' @return `file`, invisibly.
#' @export
generate_report <- function(file, project_name = "Project", project_author = NULL,
                            data_type = NULL, data_source = NULL, seed = NULL,
                            data_raw = NULL, data_final = NULL,
                            tests_results = NULL, metrics = NULL) {
  con <- file(file, open = "wt", encoding = "UTF-8")
  sink(con)
  on.exit({
    sink()
    close(con)
  }, add = TRUE)

  cat(strrep("=", 78), "\n")
  cat("SUMMARY REPORT -", project_name, "\n")
  cat(strrep("=", 78), "\n\n")
  if (!is.null(project_author)) cat("Author       :", project_author, "\n")
  cat("Date         :", format(Sys.time(), "%Y-%m-%d %H:%M"), "\n")
  if (!is.null(data_type))   cat("Data type    :", data_type, "\n")
  if (!is.null(data_source)) cat("Source       :", data_source, "\n")
  if (!is.null(seed))        cat("Seed         :", seed, "\n")
  cat("\n")

  if (!is.null(data_raw) && !is.null(data_final)) {
    cat("--- DATASET ---\n")
    cat("Raw data      :", nrow(data_raw), "rows x", ncol(data_raw), "columns\n")
    cat("Analysed data :", nrow(data_final), "rows x", ncol(data_final), "columns\n")
    cat("Rows excluded :", nrow(data_raw) - nrow(data_final), "\n\n")
  }

  if (!is.null(tests_results)) {
    cat("--- STATISTICAL TESTS ---\n")
    cat("Tests run       :", nrow(tests_results), "\n")
    if ("significatif" %in% names(tests_results)) {
      cat("Significant     :", sum(tests_results$significatif == "Oui"), "\n")
    }
    cat("\n")
  }

  if (!is.null(metrics)) {
    cat("--- MODEL PERFORMANCE ---\n")
    print(metrics, row.names = FALSE)
    cat("\n")
  }

  cat("--- LIMITATIONS AND CAVEATS ---\n")
  cat("* p-values come from automatically-selected tests: verify that the\n")
  cat("  underlying assumptions match the actual study design.\n")
  cat("* A statistical association does not establish causation.\n")
  cat("* Predictive performance is estimated on a single test set: external\n")
  cat("  validation on an independent cohort remains necessary.\n")
  cat("* Any data exclusion must be documented and justified.\n\n")

  cat(strrep("=", 78), "\n")
  cat("SESSION INFORMATION\n")
  cat(strrep("=", 78), "\n")
  print(utils::sessionInfo())
  invisible(file)
}
