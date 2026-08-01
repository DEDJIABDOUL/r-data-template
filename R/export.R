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

#' Build the content of a summary report as plain-text sections
#'
#' Internal helper shared by [generate_report()] (plain text, via `sink()`)
#' and [generate_report_pdf()] (multi-page PDF, via `graphics::text()`), so
#' the two report formats can never silently drift apart the way
#' `templates/analyse_donnees_template.R` and `R/` did for the ROC/AUC fix
#' (see `docs/project_structure.md`) — there is exactly one place that
#' decides what a report says.
#'
#' @inheritParams generate_report
#'
#' @return A list of character vectors: `header`, `dataset`, `tests`,
#'   `metrics`, `limitations` (each already wrapped to plain lines, `tests`/
#'   `metrics`/`dataset` empty when the corresponding argument is `NULL`).
#' @keywords internal
.build_report_sections <- function(project_name, project_author, data_type, data_source,
                                   seed, data_raw, data_final, tests_results, metrics) {
  header <- c(
    strrep("=", 78),
    paste("SUMMARY REPORT -", project_name),
    strrep("=", 78),
    "",
    if (!is.null(project_author)) paste("Author       :", project_author),
    paste("Date         :", format(Sys.time(), "%Y-%m-%d %H:%M")),
    if (!is.null(data_type))   paste("Data type    :", data_type),
    if (!is.null(data_source)) paste("Source       :", data_source),
    if (!is.null(seed))        paste("Seed         :", seed)
  )

  dataset <- if (!is.null(data_raw) && !is.null(data_final)) {
    c("--- DATASET ---",
      paste("Raw data      :", nrow(data_raw), "rows x", ncol(data_raw), "columns"),
      paste("Analysed data :", nrow(data_final), "rows x", ncol(data_final), "columns"),
      paste("Rows excluded :", nrow(data_raw) - nrow(data_final)))
  } else {
    character(0)
  }

  tests <- if (!is.null(tests_results)) {
    c("--- STATISTICAL TESTS ---",
      paste("Tests run       :", nrow(tests_results)),
      if ("significatif" %in% names(tests_results)) {
        paste("Significant     :", sum(tests_results$significatif == "Oui"))
      })
  } else {
    character(0)
  }

  metrics_lines <- if (!is.null(metrics)) {
    c("--- MODEL PERFORMANCE ---", utils::capture.output(print(metrics, row.names = FALSE)))
  } else {
    character(0)
  }

  limitations <- c(
    "--- LIMITATIONS AND CAVEATS ---",
    "* p-values come from automatically-selected tests: verify that the",
    "  underlying assumptions match the actual study design.",
    "* A statistical association does not establish causation.",
    "* Predictive performance is estimated on a single test set: external",
    "  validation on an independent cohort remains necessary.",
    "* Any data exclusion must be documented and justified."
  )

  list(header = header, dataset = dataset, tests = tests, metrics = metrics_lines,
       limitations = limitations)
}

#' Generate a plain-text summary report of an analysis session
#'
#' Redirects console-style output to a text file using `sink()`. Mirrors
#' section 25 of the main template ("RAPPORT FINAL"); accepts the key
#' objects as explicit arguments instead of scanning the global environment,
#' so it can be reused from any script. See [generate_report_pdf()] for a
#' PDF version that also embeds figures.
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
  sections <- .build_report_sections(project_name, project_author, data_type, data_source,
                                     seed, data_raw, data_final, tests_results, metrics)

  con <- file(file, open = "wt", encoding = "UTF-8")
  sink(con)
  on.exit({
    sink()
    close(con)
  }, add = TRUE)

  cat(paste(sections$header, collapse = "\n"), "\n\n")
  if (length(sections$dataset) > 0) cat(paste(sections$dataset, collapse = "\n"), "\n\n")
  if (length(sections$tests) > 0)   cat(paste(sections$tests, collapse = "\n"), "\n\n")
  if (length(sections$metrics) > 0) cat(paste(sections$metrics, collapse = "\n"), "\n\n")
  cat(paste(sections$limitations, collapse = "\n"), "\n\n")

  cat(strrep("=", 78), "\n")
  cat("SESSION INFORMATION\n")
  cat(strrep("=", 78), "\n")
  print(utils::sessionInfo())
  invisible(file)
}

#' Render a block of text as one (or several) PDF page(s)
#'
#' Internal helper for [generate_report_pdf()]. Uses only `graphics::text()`
#' on a blank plot — no `grid`/`gridExtra` table graphics and no
#' `rmarkdown`/pandoc/LaTeX dependency, so PDF reports work wherever this
#' project's `ggplot2` figures already work, with nothing extra to install
#' and no risk of breaking CI if a system LaTeX distribution is absent.
#'
#' @param lines Character vector, one line of text per element.
#' @param max_lines_per_page Lines are split into successive pages once this
#'   count is exceeded, so long content (e.g. `sessionInfo()`) does not
#'   overflow a single page.
#' @param cex Text size passed to `graphics::text()`.
#'
#' @return Invisibly, `NULL`. Must be called with a `grDevices::pdf()` (or
#'   similar) device already open.
#' @keywords internal
.pdf_text_pages <- function(lines, max_lines_per_page = 55, cex = 0.75) {
  lines <- lines[!vapply(lines, is.null, logical(1))]
  if (length(lines) == 0) return(invisible(NULL))
  pages <- split(lines, ceiling(seq_along(lines) / max_lines_per_page))
  for (page in pages) {
    graphics::plot.new()
    op <- graphics::par(mar = c(1, 1, 1, 1))
    on.exit(graphics::par(op), add = TRUE)
    graphics::text(x = 0, y = 1, labels = paste(page, collapse = "\n"),
                  adj = c(0, 1), family = "mono", cex = cex, xpd = NA)
  }
  invisible(NULL)
}

#' Generate a PDF summary report of an analysis session
#'
#' Companion to [generate_report()] (plain text): the same summary content
#' (built once by [.build_report_sections()], so the two never drift apart),
#' plus the key figures of the analysis embedded as full pages. Uses only
#' `grDevices`/`graphics` — already a hard dependency of every plotting
#' function in this project — so it needs no `rmarkdown`/pandoc/LaTeX
#' installation and always works wherever R itself runs.
#'
#' @param file Output PDF file path.
#' @param project_name,project_author,data_type,data_source,seed,data_raw,
#'   data_final,tests_results,metrics See [generate_report()].
#' @param figures Optional named list of `ggplot` objects to embed, one per
#'   page, in the order given (e.g. `list("ROC curve" = p_roc, "Volcano
#'   plot" = p_volcano)`). A figure that fails to `print()` (e.g. a `NULL`
#'   slipped in from an upstream step that was skipped) is replaced by a
#'   page stating so, rather than aborting the whole report.
#' @param width,height Page size in inches (default A4 portrait).
#'
#' @return `file`, invisibly.
#' @export
generate_report_pdf <- function(file, project_name = "Project", project_author = NULL,
                                data_type = NULL, data_source = NULL, seed = NULL,
                                data_raw = NULL, data_final = NULL,
                                tests_results = NULL, metrics = NULL,
                                figures = NULL, width = 8.27, height = 11.69) {
  sections <- .build_report_sections(project_name, project_author, data_type, data_source,
                                     seed, data_raw, data_final, tests_results, metrics)

  grDevices::pdf(file, width = width, height = height, onefile = TRUE)
  on.exit(grDevices::dev.off(), add = TRUE)

  .pdf_text_pages(c(sections$header, "", sections$dataset))
  if (length(sections$tests) > 0 || length(sections$metrics) > 0) {
    .pdf_text_pages(c(sections$tests, "", sections$metrics))
  }
  .pdf_text_pages(sections$limitations)

  for (nm in names(figures)) {
    fig <- figures[[nm]]
    if (is.null(fig)) next
    ok <- tryCatch({
      print(fig)
      TRUE
    }, error = function(e) {
      .pdf_text_pages(paste0("[Figure '", nm, "' could not be rendered: ",
                            conditionMessage(e), "]"))
      FALSE
    })
  }

  .pdf_text_pages(c("=== SESSION INFORMATION ===", "",
                    utils::capture.output(print(utils::sessionInfo()))))
  invisible(file)
}
