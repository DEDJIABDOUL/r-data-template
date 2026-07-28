# Data Import

Single entry point: `import_data(source, ...)` in [`R/import.R`](../R/import.R)
(same logic as section 04 of the main template), dispatching to one function
per format. **Golden rule**: the returned object is treated as read-only raw
data everywhere downstream — every transformation creates a new object
(`data_clean`, `data_final`, ...) so the pipeline stays traceable.

## CSV / TXT

```r
df <- import_csv("data/raw/data.csv", sep = ";", dec = ",",
                 na = c("", "NA", "?", "999"))
```

| Situation | Setting |
|---|---|
| Standard CSV | `sep = ","`, `dec = "."` |
| French-locale Excel export | `sep = ";"`, `dec = ","` |
| Tab-separated | `sep = "\t"` |
| Custom missing codes | `na = c(...)` |

Uses `readr::read_delim()` when available (faster, more robust encoding
detection) and falls back to `utils::read.csv()` otherwise.

## Excel

```r
df <- import_excel("data/raw/data.xlsx", sheet = "Sheet1")
```

Requires the `readxl` package. Errors clearly if it is missing.

## RDS

```r
df <- import_rds("data/processed/my_data.rds")
```

Preferred over CSV when you need to preserve R-specific types (factors,
dates) exactly — CSV round-trips everything through text.

## SQL (SQLite / PostgreSQL / MySQL)

```r
df <- import_sql(
  query  = "SELECT * FROM patients WHERE enrolled = 1",
  driver = "postgres",
  dbname = "clinical_db",
  host   = Sys.getenv("DB_HOST"),
  port   = Sys.getenv("DB_PORT"),
  user   = Sys.getenv("DB_USER"),
  password = Sys.getenv("DB_PASSWORD")
)
```

**Never hard-code credentials.** Read them from environment variables (as
above) set via a local, git-ignored `.Renviron` file — see
[`.Renviron.example`](../.Renviron.example) for the template and
[`SECURITY.md`](../SECURITY.md) for the full policy. Additional drivers
(`RSQLite`, `RPostgres`, `RMariaDB`) are installed on demand, not by default.

## Demo dataset

```r
df <- import_demo()
```

Downloads the public [UCI Heart Disease (Cleveland)
dataset](https://archive.ics.uci.edu/dataset/45/heart+disease) — 303
patients, 14 variables, no personally identifiable information. Falls back
to `simulate_dataset()` automatically if there is no network connection, so
example code always runs.

## Combining several sources

`import_multi()` imports and combines several sources in one call, in either
of the two situations that actually come up in practice:

```r
# Same schema repeated across files (several centres/waves) -> stack rows
res <- import_multi(
  list(list(source = "csv", path = "data/raw/centre_a.csv", name = "centre_a"),
       list(source = "csv", path = "data/raw/centre_b.csv", name = "centre_b")),
  mode = "bind_rows")

res$report      # ALWAYS inspect this first: columns missing from a source,
                 # or present everywhere but with an inconsistent type
data_raw <- res$data   # combined data frame, with a `.source` column

# Complementary variables for the same subjects (e.g. clinical + genomic
# data for the same patients) -> join on a common key
res <- import_multi(
  list(list(source = "csv", path = "data/raw/clinical.csv", name = "clinical"),
       list(source = "csv", path = "data/raw/genomic.csv",  name = "genomic")),
  mode = "full_join", by = "patient_id")
```

Column names are harmonised with `janitor::clean_names()` by default
(`harmonize_names = TRUE`) before combining, so `"Patient ID"` /
`"patient_id"` / `"PatientID"` across files are recognised as the same
column. **This never silently drops or misaligns a column** — `res$report`
lists every column missing from at least one source and every column with
an inconsistent type across sources, so you catch a schema mismatch before
it corrupts downstream statistics rather than after.

For 3+ sources sharing a non-`by` column name under `mode = "full_join"`,
rename conflicting columns first — see the function's documentation
(`?import_multi`) for why.

## Adding a new source

1. Write `import_xxx()` returning a `data.frame`.
2. Add a case to the `switch()` in `import_data()`
   ([`R/import.R`](../R/import.R) or template section 04).
3. Set `DATA_SOURCE <- "xxx"` (template) or call `import_data("xxx", ...)`.

**Planned / not yet implemented:** Parquet (`arrow::read_parquet()`), JSON
(`jsonlite::fromJSON()`) and REST-API sources are mentioned as extension
points in the template's comments but have no `import_*()` function in this
repository yet — the pattern above is how you would add one.
