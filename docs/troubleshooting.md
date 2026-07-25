# Troubleshooting

## "package not found" / installation hangs or fails

* First, try `renv::restore()` instead of relying on `AUTO_INSTALL <-
  TRUE` — it installs pinned, known-good versions rather than resolving
  the latest dependency tree, which is what we observed causing very slow
  or fragile installs in practice (see the note in
  [`installation.md`](installation.md)).
* If a specific package needs compilation and you don't have a C/C++/Fortran
  toolchain: on Windows install **Rtools** (matching your R version) from
  <https://cran.r-project.org/bin/windows/Rtools/>; on macOS install Xcode
  Command Line Tools (`xcode-select --install`); on Linux install
  `r-base-dev` (or your distro's equivalent) plus any headers the error
  message names (e.g. `libcurl4-openssl-dev`, `libxml2-dev`).
* If only an optional package is missing, most functions in this
  repository degrade gracefully via `has_pkg()` checks rather than
  erroring — check the console for a specific warning naming the skipped
  section instead of assuming something is broken.

## "cannot use 'paired' in formula method" (t.test / wilcox.test)

This was a real bug we found and fixed while validating this template: as
of R >= 4.6, `t.test.formula()`/`wilcox.test.formula()` reject the `paired`
argument entirely when passed through the `x ~ g` formula interface — even
when `paired = FALSE`. `test_numeric_by_group()`
([`R/statistics.R`](../R/statistics.R)) and the equivalent code in
`templates/analyse_donnees_template.R` (section 14.2) both work around this
by splitting the groups and calling the `x =`/`y =` vector form instead,
which has always supported `paired` and behaves identically across R
versions. If you see this error anywhere else in code you've added, apply
the same fix.

## SQL connection errors

* `"could not find function ..."` — install the driver package for your
  database: `RSQLite`, `RPostgres`, or `RMariaDB` (not installed by
  default — see [`data_import.md`](data_import.md)).
* Never hard-code a password in a script. Use `Sys.getenv("DB_PASSWORD")`
  with a local, git-ignored `.Renviron` (see
  [`.Renviron.example`](../.Renviron.example)).
* Connection refused / timeout — verify `host`/`port` are reachable from
  your machine (VPN, firewall) independent of R.

## Path / file-not-found errors

* Run scripts from the **repository root** (`Rscript
  examples/medical/analysis.R`, not from inside `examples/medical/`) —
  every path in this repository is relative to the root, and the
  `find_repo_root()` helper at the top of each example script assumes it
  can walk up to find `R/load_all.R`.
* On Windows, avoid backslashes in paths written in R code — use
  `file.path()` or forward slashes; R accepts forward slashes on Windows
  natively.

## Encoding issues (accented characters look wrong)

* `import_csv()` and `save_table()` both default to UTF-8. If your source
  file was saved in a different encoding (common with older
  Windows-exported CSVs, e.g. Latin-1/`cp1252`), pass the correct encoding
  explicitly, e.g. `readr::read_delim(path, locale =
  readr::locale(encoding = "latin1"))`, or re-save the source file as
  UTF-8 before importing.

## R version mismatches

* Check `R.version.string`. This template was developed and tested against
  R 4.6. `renv::restore()` will warn if your R version doesn't match
  `renv.lock`'s recorded version — a mismatch doesn't always break things,
  but is the first thing to check if you see an error that doesn't
  reproduce in this documentation.

## `renv` issues

* `renv::status()` shows what's out of sync between your library,
  `renv.lock`, and your code's actual `library()`/`::` calls.
* If `renv::restore()` fails on one specific package, try installing that
  package manually first (`install.packages("pkgname")`), then re-run
  `renv::restore()` — this often resolves transient CRAN-mirror issues.
* `renv::deactivate()` temporarily disables `renv` for the project if you
  need to debug whether an issue is `renv`-related at all.

## The pipeline crashed partway through the template

* Every section (`if (RUN_X) { ... }`) is designed to be independently
  skippable — check which section's banner (`===...=== \nXX. SECTION
  NAME`) was last printed before the error, and read that section's
  `OBJECTIF`/`DESCRIPTION` comment block to understand what it expects to
  already exist (e.g. section 09 needs `data_clean` to have been through
  section 07's type conversion — variable types computed on `data_raw` in
  section 05 are intentionally recomputed after cleaning for exactly this
  reason).
* Re-run from the top after a config change to section 01 — later sections
  assume earlier ones ran in order within the same session.

## Still stuck?

Open an issue using the **bug report** template
([`.github/ISSUE_TEMPLATE/bug_report.yml`](../.github/ISSUE_TEMPLATE/bug_report.yml))
with your R version, OS, the exact error message, and a minimal
reproducible example.
