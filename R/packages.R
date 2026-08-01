# ==============================================================================
# R/packages.R
# ------------------------------------------------------------------------------
# Package management engine, extracted verbatim (logic-wise) from section 02
# of templates/analyse_donnees_template.R.
# ==============================================================================

#' Install (if needed) and load a set of packages
#'
#' Checks each package with `requireNamespace()` so nothing is reinstalled on
#' every run, installs missing ones only when `auto_install = TRUE`, then
#' loads them if `load = TRUE`. Failures are reported as a warning rather
#' than an error, so a single unavailable package never stops a whole script.
#'
#' @param pkgs Character vector of package names.
#' @param load Attach the successfully-installed packages with `library()`.
#' @param bioc Install via `BiocManager::install()` instead of
#'   `install.packages()`. Use for Bioconductor packages (e.g. `"limma"`).
#' @param auto_install Install missing packages automatically.
#' @param cran_mirror CRAN mirror URL used for `install.packages()`.
#'
#' @return Invisibly, a list with `ok` (installed/available packages) and
#'   `missing` (packages that could not be made available).
#' @export
ensure_packages <- function(pkgs, load = TRUE, bioc = FALSE,
                            auto_install = TRUE,
                            cran_mirror = "https://cloud.r-project.org") {
  installed <- character(0)
  missing   <- character(0)

  for (p in pkgs) {
    if (requireNamespace(p, quietly = TRUE)) {
      installed <- c(installed, p)
    } else if (isTRUE(auto_install)) {
      message("[packages] Installing: ", p)
      ok <- tryCatch({
        if (bioc) {
          if (!requireNamespace("BiocManager", quietly = TRUE)) {
            utils::install.packages("BiocManager", repos = cran_mirror)
          }
          BiocManager::install(p, ask = FALSE, update = FALSE)
        } else {
          utils::install.packages(p, repos = cran_mirror, dependencies = TRUE)
        }
        requireNamespace(p, quietly = TRUE)
      }, error = function(e) FALSE)
      if (isTRUE(ok)) installed <- c(installed, p) else missing <- c(missing, p)
    } else {
      missing <- c(missing, p)
    }
  }

  if (load) {
    for (p in installed) {
      suppressPackageStartupMessages(library(p, character.only = TRUE))
    }
  }

  if (length(missing) > 0) {
    warning("Packages unavailable (dependent sections will be skipped): ",
            paste(missing, collapse = ", "), call. = FALSE)
  }
  invisible(list(ok = installed, missing = missing))
}

#' Check whether one or more packages are available, without loading them
#'
#' Used throughout the template and the R/ modules to make every section
#' tolerant to a missing optional package: the code degrades gracefully
#' instead of stopping the whole script.
#'
#' @param p Character vector of package names.
#'
#' @return `TRUE` if every package in `p` is available.
#' @export
#'
#' @examples
#' has_pkg("base")
#' has_pkg(c("stats", "utils"))
has_pkg <- function(p) all(vapply(p, requireNamespace, logical(1), quietly = TRUE))

#' Standard package groups used by the template and examples
#'
#' Note: `effectsize` is intentionally NOT included in `stats`, even though
#' the original single-file template lists it. It is never actually called
#' by any function in this repository (Cohen's d and eta-squared are
#' computed directly with base R in [test_numeric_by_group()]), and on some
#' CRAN mirrors it pulls a very heavy transitive dependency chain
#' (brms/rstan/Stan) that can make a first install take a very long time.
#' Add it back explicitly if you need its extra functionality (e.g.
#' `interpret_d()`, CI on eta-squared).
#'
#' @return A named list of character vectors, one per functional category
#'   (`core`, `viz`, `import`, `stats`, `ml`, `biostat`, `bioc`, `reporting`).
#' @export
package_groups <- function() {
  list(
    core = c("dplyr", "tidyr", "readr", "stringr", "purrr", "tibble", "janitor"),
    viz  = c("ggplot2", "scales", "patchwork", "RColorBrewer"),
    import = c("readxl", "DBI"),
    stats  = c("rstatix", "broom", "car"),
    ml     = c("caret", "pROC"),
    biostat = c("survival", "survminer"),
    bioc    = c("limma"),
    # 'knitr' is already an incidental dependency of this project (it builds
    # vignettes/introduction.Rmd), but was never declared as something the
    # R/ modules themselves use - see print_table() in R/utils.R, which
    # relies on it for readable console table output.
    reporting = c("knitr")
  )
}
