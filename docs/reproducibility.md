# Reproducibility

Also documented as section 26 ("checklist") of the main template — this page
expands on each point.

## 1. Random seed

```r
set.seed(SEED)   # SEED <- 123 by default, template section 01
```

Called before every random operation (train/test split, k-means, bootstrap).
Every function in `R/` that involves randomness takes an explicit `seed`
argument with the same default (123) rather than relying on a prior
`set.seed()` call having been made — see e.g. `train_ml_model(..., seed =
123)`, `run_kmeans(..., seed = 123)`.

**Do not change the seed mid-analysis** — doing so makes prior results
non-reproducible without documenting exactly when the change happened.

## 2. Package versions — `renv`

```r
install.packages("renv")
renv::init()       # first time in a new project: creates renv.lock + local library
renv::snapshot()    # record the current state of installed packages
renv::restore()      # reproduce that exact state on another machine
```

`renv.lock` in this repository pins the versions used during development.
Run `renv::restore()` right after cloning — see
[`installation.md`](installation.md).

## 3. Version control — Git / GitHub

```bash
git init
git add .
git commit -m "Initial analysis"
git remote add origin https://github.com/<user>/<repo>.git
git push -u origin main
```

[`.gitignore`](../.gitignore) already excludes `.Rhistory`, `.RData`,
`.Rproj.user/`, `renv/library/`, and your own `data/raw/` /
`data/processed/` / top-level `results/` — **never** commit
patient-identifying data, credentials, or API tokens (see
[`SECURITY.md`](../SECURITY.md)).

## 4. Relative paths

Use a project-relative path convention (e.g. the `here` package, or simply
running everything from the repository root as this project's scripts do)
rather than `setwd("C:/Users/me/Desktop/...")`, which makes code
unrunnable on any other machine. Every script in this repository resolves
paths relative to the repository root (see the `find_repo_root()` helper at
the top of each `examples/*/analysis.R`) — there are no absolute,
machine-specific paths anywhere in this codebase.

## 5. Reports — plain text and PDF

```r
generate_report(file.path(dirs$reports, "summary_report.txt"),
                project_name = "My analysis", data_raw = data_raw, data_final = data_final,
                tests_results = tests_results, metrics = metrics)

generate_report_pdf(file.path(dirs$reports, "summary_report.pdf"),
                    project_name = "My analysis", data_raw = data_raw, data_final = data_final,
                    tests_results = tests_results, metrics = metrics,
                    figures = list("ROC curve" = p_roc, "Volcano plot" = p_volcano))
```

[`generate_report_pdf()`](../R/export.R) is the PDF counterpart of
[`generate_report()`](../R/export.R): the same summary content (dataset size,
test results, model metrics, limitations, session info — both are built from
one shared internal helper, `.build_report_sections()`, so they cannot
silently drift apart) plus the key `ggplot` figures of the analysis embedded
as full pages, one per named entry in `figures`. It renders with
`grDevices::pdf()` + `graphics::text()` only — no `rmarkdown`/pandoc/LaTeX
dependency, so it always works wherever this project's own figures already
render, with nothing extra to install and no risk of a missing system LaTeX
distribution breaking CI. All three `examples/*/analysis.R` call it at the
end, alongside the plain-text report.

For a richer, narrative write-up beyond a fixed summary template, the
template's sections could still be split into R Markdown/Quarto chunks:

```r
quarto::quarto_render("report.qmd")
```

The [`vignettes/`](../vignettes/) directory is the intended home for
longer-form, narrative `.Rmd` write-ups.

## 6. Session information

Every `generate_report()`/`generate_report_pdf()` call appends
`utils::sessionInfo()` (R version, platform, attached package versions) to
the report — this is what lets a reader diagnose a version-specific
discrepancy months later.

## 7. Sensitive data

Pseudonymisation, encryption, RGPD/HIPAA compliance and the relevant
ethics/IRB approval are the analyst's responsibility — this template does
not implement or verify any of them. Never commit identifying data to a
public repository, and never send it to a third-party online service. See
[`data/README.md`](../data/README.md) and [`SECURITY.md`](../SECURITY.md).

## Recommended project structure for a new analysis

```
my_project/
├── my_project.Rproj
├── renv.lock
├── data/
│   ├── raw/          (read-only, git-ignored)
│   └── processed/     (regenerable, git-ignored)
├── R/                 (reusable functions, if you split your own logic out)
├── analyse_donnees_template.R   (copied from templates/, edited)
├── results/
│   └── tables/ figures/ models/ predictions/ reports/
└── README.md
```
