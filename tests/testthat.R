# ==============================================================================
# tests/testthat.R
# ------------------------------------------------------------------------------
# Entry point for `Rscript tests/testthat.R` or `R CMD check`-style test runs.
# Sources every module in R/ (see R/load_all.R) before running the suite in
# tests/testthat/.
# ==============================================================================

library(testthat)

# Locate the repository root without depending on the 'here' package: walk
# up from the working directory until R/load_all.R is found. Works whether
# tests are launched from the repo root (Rscript tests/testthat.R) or from
# an R session started inside tests/.
find_root <- function(start = getwd()) {
  d <- normalizePath(start, mustWork = TRUE)
  for (i in 1:5) {
    if (file.exists(file.path(d, "R", "load_all.R"))) return(d)
    parent <- dirname(d)
    if (parent == d) break
    d <- parent
  }
  stop("Could not locate the repository root (R/load_all.R not found).")
}

root <- find_root()
source(file.path(root, "R", "load_all.R"))

test_results <- test_dir(file.path(root, "tests", "testthat"),
                         package = NULL, stop_on_failure = TRUE)
