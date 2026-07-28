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

#' Compare column names/types across several data frames
#'
#' Internal helper for [import_multi()]. Surfaces exactly the two things
#' that silently corrupt a "just `rbind()`/`merge()` them" combine: a column
#' present in some sources but not others, and a column present everywhere
#' but with a different type (e.g. `id` read as character in one file and
#' numeric in another).
#'
#' @param dfs A named list of data frames.
#'
#' @return A data frame: `colonne`, `n_sources`, `sources_manquantes`,
#'   `types`, `type_coherent`; problem rows (missing somewhere, or
#'   inconsistent type) sorted first.
#' @keywords internal
.compare_schemas <- function(dfs) {
  all_cols <- unique(unlist(lapply(dfs, names)))
  res <- do.call(rbind, lapply(all_cols, function(col) {
    present_in <- names(dfs)[vapply(dfs, function(d) col %in% names(d), logical(1))]
    types <- vapply(dfs[present_in], function(d) class(d[[col]])[1], character(1))
    data.frame(
      colonne            = col,
      n_sources          = length(present_in),
      sources_manquantes = paste(setdiff(names(dfs), present_in), collapse = ", "),
      types              = paste(unique(types), collapse = ", "),
      type_coherent      = length(unique(types)) <= 1,
      row.names = NULL
    )
  }))
  res[order(res$type_coherent, res$n_sources), ]
}

#' Stack several data frames, aligning columns and flagging their origin
#'
#' Like `dplyr::bind_rows()` (used when available): missing columns are
#' filled with `NA` rather than causing an error, unlike base `rbind()`.
#'
#' @param dfs A named list of data frames.
#'
#' @return A single combined data frame with an added `.source` column.
#' @keywords internal
.bind_rows_safe <- function(dfs) {
  if (has_pkg("dplyr")) {
    return(as.data.frame(dplyr::bind_rows(dfs, .id = ".source")))
  }
  all_cols <- unique(unlist(lapply(dfs, names)))
  combined <- do.call(rbind, lapply(names(dfs), function(nm) {
    d <- dfs[[nm]]
    for (col in setdiff(all_cols, names(d))) d[[col]] <- NA
    d <- d[all_cols]
    d$.source <- nm
    d
  }))
  as.data.frame(combined)
}

#' Full outer join of several data frames on a common key
#'
#' @param dfs A named list of data frames.
#' @param by Character vector of common key column name(s).
#'
#' @return A single combined data frame (rows kept even when only present in
#'   some sources; unmatched cells become `NA`).
#' @keywords internal
.full_join_all <- function(dfs, by) {
  missing_by <- vapply(dfs, function(d) !all(by %in% names(d)), logical(1))
  if (any(missing_by)) {
    stop("`by` column(s) missing from source(s): ",
        paste(names(dfs)[missing_by], collapse = ", "))
  }
  as.data.frame(Reduce(function(x, y) merge(x, y, by = by, all = TRUE), dfs))
}

#' Import and combine several data sources into one data frame
#'
#' Two combination modes, matching the two situations that actually come up:
#' the same schema repeated across files (several centres, several
#' collection waves -> stack rows) or complementary variables for the same
#' subjects spread across files (e.g. clinical data in one file, genomic
#' data in another, joined on patient ID).
#'
#' Unlike a bare `rbind()`/`merge()`, this never silently drops or misaligns
#' a column: [`.compare_schemas()`] reports every column that is missing
#' from at least one source, or whose type is inconsistent across sources,
#' *before* you rely on the combined result.
#'
#' @param sources A list of argument-lists, each forwarded as-is to
#'   [import_data()] (e.g. `list(source = "csv", path = "site_a.csv")`).
#'   Give each one an optional `name` element to label it in the report and
#'   in the `.source` column (`mode = "bind_rows"`); otherwise sources are
#'   named `source_1`, `source_2`, ...
#' @param mode `"bind_rows"` (stack rows of the same schema - e.g. multiple
#'   centres/waves) or `"full_join"` (join on `by` - e.g. clinical + genomic
#'   data for the same subjects).
#' @param by Character vector of common key column name(s). Required, and
#'   used only, when `mode = "full_join"`.
#' @param harmonize_names Apply `janitor::clean_names()` (if installed) to
#'   every source before combining, so `"Patient ID"` / `"patient_id"` /
#'   `"PatientID"` are recognised as the same column. Default `TRUE`.
#'
#' @return A list with `data` (the combined data frame) and `report` (the
#'   [`.compare_schemas()`] table) — always inspect `report` before treating
#'   `data` as analysis-ready.
#'
#' @section Limitation:
#' For `mode = "full_join"` with three or more sources sharing a non-`by`
#' column name, the pairwise `.x`/`.y` suffixes applied by successive
#' `merge()` calls can become ambiguous. Rename conflicting columns (or set
#' `harmonize_names = FALSE` and rename manually) before calling this
#' function in that case.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' res <- import_multi(
#'   list(list(source = "csv", path = "data/raw/centre_a.csv", name = "centre_a"),
#'        list(source = "csv", path = "data/raw/centre_b.csv", name = "centre_b")),
#'   mode = "bind_rows")
#' res$report                 # inspect column alignment issues first
#' data_raw <- res$data
#' }
import_multi <- function(sources, mode = c("bind_rows", "full_join"), by = NULL,
                         harmonize_names = TRUE) {
  mode <- match.arg(mode)
  if (mode == "full_join" && is.null(by)) {
    stop("`by` is required when mode = 'full_join' (the common ID column name).")
  }
  if (length(sources) < 2) stop("Provide at least two sources to combine.")

  src_names <- vapply(seq_along(sources), function(i) {
    sources[[i]]$name %||% paste0("source_", i)
  }, character(1))

  dfs <- lapply(sources, function(s) {
    s$name <- NULL
    df <- do.call(import_data, s)
    if (isTRUE(harmonize_names) && has_pkg("janitor")) df <- janitor::clean_names(df)
    df
  })
  names(dfs) <- src_names

  report <- .compare_schemas(dfs)
  combined <- if (mode == "bind_rows") .bind_rows_safe(dfs) else .full_join_all(dfs, by)

  list(data = combined, report = report)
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
