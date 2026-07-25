# ==============================================================================
# R/import.R
# ------------------------------------------------------------------------------
# Multi-source data import, extracted from section 04 of
# templates/analyse_donnees_template.R.
#
# GOLDEN RULE (kept from the template): the object returned by import_data()
# should be treated as read-only raw data. Every transformation must create a
# new object (data_clean, data_final, ...) so the pipeline stays traceable.
# ==============================================================================

#' Import a CSV/TXT file
#'
#' @param path Path to the file.
#' @param sep Field separator (`","`, `";"`, `"\t"`, ...).
#' @param dec Decimal mark (`"."` or `","`).
#' @param na Character vector of strings to treat as `NA`.
#' @param header Does the file have a header row?
#'
#' @return A data frame.
#' @export
#'
#' @examples
#' \dontrun{
#' data <- import_csv("data/raw/data.csv")
#' }
import_csv <- function(path, sep = ",", dec = ".",
                       na = c("", "NA", "N/A", "?", "-", "999", "missing"),
                       header = TRUE) {
  if (!file.exists(path)) stop("File not found: ", path)
  if (has_pkg("readr")) {
    as.data.frame(readr::read_delim(path, delim = sep, na = na,
                                    show_col_types = FALSE,
                                    locale = readr::locale(decimal_mark = dec),
                                    col_names = header))
  } else {
    utils::read.csv(path, sep = sep, dec = dec, na.strings = na, header = header)
  }
}

#' Import an Excel file
#'
#' @param path Path to the `.xls`/`.xlsx` file.
#' @param sheet Sheet name or index.
#' @param na Character vector of strings to treat as `NA`.
#'
#' @return A data frame.
#' @export
import_excel <- function(path, sheet = 1,
                         na = c("", "NA", "N/A", "?", "-", "999", "missing")) {
  if (!has_pkg("readxl")) stop("Package 'readxl' is required for Excel import.")
  if (!file.exists(path)) stop("File not found: ", path)
  as.data.frame(readxl::read_excel(path, sheet = sheet, na = na))
}

#' Import data from a SQL database
#'
#' Supports SQLite, PostgreSQL and MySQL/MariaDB via DBI. Credentials should
#' never be hard-coded: pass them from environment variables
#' (`Sys.getenv("DB_PASSWORD")`), see `.Renviron.example` and
#' `docs/data_import.md`.
#'
#' @param query SQL query to execute.
#' @param driver One of `"sqlite"`, `"postgres"`, `"mysql"`.
#' @param dbname Database name or, for SQLite, the file path.
#' @param host,port,user,password Connection parameters (ignored for SQLite).
#'
#' @return A data frame with the query result.
#' @export
import_sql <- function(query, driver = "sqlite", dbname = "data/raw/base.sqlite",
                       host = NULL, port = NULL, user = NULL, password = NULL) {
  if (!has_pkg("DBI")) stop("Package 'DBI' is required for SQL import.")
  con <- switch(
    driver,
    "sqlite"   = { if (!has_pkg("RSQLite")) stop("Install RSQLite.")
                   DBI::dbConnect(RSQLite::SQLite(), dbname = dbname) },
    "postgres" = { if (!has_pkg("RPostgres")) stop("Install RPostgres.")
                   DBI::dbConnect(RPostgres::Postgres(), dbname = dbname,
                                  host = host, port = port,
                                  user = user, password = password) },
    "mysql"    = { if (!has_pkg("RMariaDB")) stop("Install RMariaDB.")
                   DBI::dbConnect(RMariaDB::MariaDB(), dbname = dbname,
                                  host = host, port = port,
                                  user = user, password = password) },
    stop("Unknown driver: ", driver)
  )
  on.exit(DBI::dbDisconnect(con), add = TRUE)
  DBI::dbGetQuery(con, query)
}

#' Import a serialised R object (`.rds`)
#'
#' @param path Path to the `.rds` file.
#'
#' @return A data frame.
#' @export
import_rds <- function(path) {
  if (!file.exists(path)) stop("File not found: ", path)
  as.data.frame(readRDS(path))
}

#' Import the built-in demonstration dataset (UCI Heart Disease)
#'
#' Downloads the Cleveland Heart Disease dataset (303 patients, 14 variables,
#' public UCI Machine Learning Repository). Falls back to `simulate_dataset()`
#' when no network connection is available, so the template always runs.
#'
#' @param seed Seed used by the fallback simulation.
#'
#' @return A data frame.
#' @export
import_demo <- function(seed = 123) {
  url_uci <- paste0("https://archive.ics.uci.edu/ml/machine-learning-databases/",
                    "heart-disease/processed.cleveland.data")
  cols <- c("age", "sex", "cp", "trestbps", "chol", "fbs", "restecg",
            "thalach", "exang", "oldpeak", "slope", "ca", "thal", "target")
  df <- tryCatch(
    utils::read.csv(url(url_uci), header = FALSE, na.strings = "?"),
    error = function(e) {
      warning("Download failed (no network?). Using a simulated dataset instead.")
      NULL
    })
  if (is.null(df)) return(simulate_dataset(seed = seed))
  colnames(df) <- cols
  df
}

#' Simulate a small clinical-style dataset
#'
#' Used as an offline fallback for `import_demo()` and in tests/examples that
#' must not depend on network access.
#'
#' @param n Number of rows to simulate.
#' @param seed Random seed.
#'
#' @return A simulated data frame with the same columns as the demo dataset.
#' @export
simulate_dataset <- function(n = 300, seed = 123) {
  set.seed(seed)
  data.frame(
    age      = round(stats::rnorm(n, 55, 9)),
    sex      = sample(0:1, n, TRUE, prob = c(0.32, 0.68)),
    trestbps = round(stats::rnorm(n, 131, 17)),
    chol     = round(stats::rnorm(n, 246, 51)),
    thalach  = round(stats::rnorm(n, 150, 23)),
    oldpeak  = round(abs(stats::rnorm(n, 1, 1.1)), 1),
    cp       = sample(1:4, n, TRUE),
    target   = sample(0:1, n, TRUE)
  )
}

#' Dispatch data import by source type
#'
#' Single entry point used by the template, regardless of the underlying
#' format. To add a new source: write an `import_xxx()` function returning a
#' data frame, then add `"xxx" = import_xxx(...)` to the `switch()` below.
#'
#' @param source One of `"csv"`, `"excel"`, `"sql"`, `"rds"`, `"demo"`.
#' @param ... Additional arguments forwarded to the underlying `import_*()`
#'   function (e.g. `path`, `sep`, `sheet`, `query`).
#'
#' @return A data frame.
#' @export
#'
#' @examples
#' \dontrun{
#' data_raw <- import_data("demo")
#' }
import_data <- function(source = "demo", ...) {
  df <- switch(
    source,
    "csv"   = import_csv(...),
    "excel" = import_excel(...),
    "sql"   = import_sql(...),
    "rds"   = import_rds(...),
    "demo"  = import_demo(...),
    stop("Unrecognised data source: ", source)
  )
  as.data.frame(df)
}
