# Universal R Data Analysis Template

*A modular, reproducible and extensible R template for medical, biological, clinical and genomic data analysis.*

[![R tests](https://github.com/DEDJIABDOUL/r-data-template/actions/workflows/R-CMD-check.yml/badge.svg)](https://github.com/DEDJIABDOUL/r-data-template/actions/workflows/R-CMD-check.yml)
[![Lint](https://github.com/DEDJIABDOUL/r-data-template/actions/workflows/lint.yml/badge.svg)](https://github.com/DEDJIABDOUL/r-data-template/actions/workflows/lint.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![R >= 4.1](https://img.shields.io/badge/R-%3E%3D%204.1-276DC3?logo=r)](https://www.r-project.org/)
[![Reproducibility: renv](https://img.shields.io/badge/reproducibility-renv-brightgreen)](https://rstudio.github.io/renv/)
[![Style: tidyverse](https://img.shields.io/badge/style-tidyverse-1a162d)](https://style.tidyverse.org/)

> The two workflow badges above will show "no status" until the first push
> triggers `.github/workflows/R-CMD-check.yml` and `lint.yml` on GitHub.

## What this is

A copy-paste-and-go R template for analysing tabular data in medical,
clinical, biological and genomic/omics contexts — quality control, cleaning,
exploratory analysis, statistical testing, visualisation, machine learning,
survival analysis, and a genomics-specific differential-expression pipeline.

It exists because most "data analysis starter" repos are either a single
600-line script that only works for one dataset, or a full R package that is
overkill for a one-off analysis. This project tries to sit in between:

* **[`templates/analyse_donnees_template.R`](templates/analyse_donnees_template.R)**
  is a single, self-contained, ~2,900-line canvas (26 documented sections).
  Copy it into a new project, edit the configuration block at the top, and
  run only the sections you need. It has no dependency on the rest of this
  repository — it is designed to be lifted out and used standalone.
* **[`R/`](R/)** contains the same underlying logic, refactored into ~90
  small, independently-tested, documented functions across 21 modules
  (`source()`-able, see [`R/load_all.R`](R/load_all.R)) for people who want to
  compose their own pipeline instead of editing a monolithic script. The
  three worked [`examples/`](examples/) are built entirely on top of `R/`.
* **[`documentation/index.html`](documentation/index.html)** is a browsable,
  self-contained HTML reference of every module and function in `R/` —
  signature, description and a runnable code example each, organised in
  pipeline order and illustrated end-to-end with the real output of the
  medical example (UCI Heart Disease). Open it directly in a browser; no
  server or build step required.

Both are kept in sync conceptually (same statistical logic, same defaults)
but are not code-duplicated in lockstep — see
[`docs/project_structure.md`](docs/project_structure.md) for the reasoning.

**Audience:** students learning R for data analysis, data analysts,
bioinformatics/biostatistics students, clinical/biological researchers, and
R developers who want a documented reference for a defensible statistical
pipeline (adaptive test selection, multiple-testing correction, train/test
discipline for ML, proportional-hazards checks, FDR-controlled differential
expression).

**⚠️ Not a diagnostic tool.** This project is intended for research,
educational and analytical purposes. It is not a medical diagnostic tool and
must not be used for clinical decision-making without independent validation
and regulatory approval. See [`docs/medical_data.md`](docs/medical_data.md).

## Features

| Area | What's implemented |
|---|---|
| Import | CSV, Excel, RDS, SQL (SQLite/PostgreSQL/MySQL via DBI), built-in demo dataset (UCI Heart Disease), multi-source combination (`import_multi()`: stack rows or join on a key, with a column-alignment report) |
| Pipeline resilience | `run_step()`/`pipeline_status()`: isolate a step's failure instead of stopping the whole script, with optional on-disk checkpointing so a re-run doesn't recompute finished steps |
| Quality control | Duplicates, constant/near-constant columns, missing values, rare factor levels, implausible values |
| Cleaning | Column-name standardisation, explicit type conversion, safe factor recoding |
| Missing data | Quantification + 5 strategies (none / drop rows / drop columns / median-mode / multiple imputation via `mice`) |
| Outliers | IQR (Tukey), z-score, robust (MAD) z-score, winsorisation |
| EDA | Auto-generated distribution, categorical, scatter, and group-comparison plots |
| Statistics | Adaptive test selection (t/Welch/Mann-Whitney/ANOVA/Kruskal-Wallis/Chi²/Fisher) with normality/variance checks, effect sizes, Benjamini-Hochberg / Bonferroni correction |
| Visualization | `ggplot2` + `patchwork`, colour-blind-safe palette, publication export (300–600 dpi, PNG/PDF/TIFF); ridgeline, lollipop, dumbbell and Manhattan-style plots for domain-specific comparisons |
| Multivariate | Logistic/linear regression, odds ratios + forest plot, VIF, AIC stepwise selection |
| Dimensionality reduction | PCA (scree, individuals, variable loadings), k-means (elbow method) |
| Machine learning | `caret`-based training (logistic/linear/random forest/SVM/kNN/xgboost), stratified split, cross-validation, no data leakage by design, explicit `positive_class` (never inferred silently from factor level order) |
| Model evaluation | Accuracy, sensitivity/specificity, F1, AUC/ROC (direction derived from `positive_class`, not level order), confusion matrix, RMSE/MAE/R² |
| Survival analysis | Kaplan-Meier, log-rank test, Cox proportional hazards, `cox.zph()` assumption check |
| Genomics/omics | Low-expression filtering, normalisation, PCA batch-effect QC, differential expression (`limma`, with a dependency-free fallback), volcano plot, Manhattan-style plot, heatmap |

Anything not in this table (e.g. a fourth example template, cloud data
connectors) is **not implemented** — see the individual `docs/*.md` pages for
explicit "Planned" / "Not yet implemented" notes rather than aspirational
claims.

## Pipeline

```
Data Source
    ↓
Import
    ↓
Quality Control
    ↓
Cleaning
    ↓
Preprocessing (missing data, outliers, transformation)
    ↓
EDA
    ↓
Statistics
    ↓
Visualization
    ↓
Machine Learning  →  Model Evaluation
    ↓
Results (tables, figures, models, reports)
    ↓
Export
```

## Quick start

```r
# 1. Clone the repository, then open it in RStudio (or set it as your
#    working directory in a plain R session).

# 2. Restore the exact package versions used to develop this template.
install.packages("renv")
renv::restore()

# 3. Open templates/analyse_donnees_template.R and run it as-is: with the
#    default DATA_SOURCE <- "demo" it downloads the public UCI Heart Disease
#    dataset (or simulates an equivalent one if you're offline) and runs the
#    full pipeline end to end.

# 4. Inspect results/ (figures, tables, models, reports) - or look at
#    examples/medical/results/ for output already generated by this repo.
```

Prefer composing functions instead of editing a script? See
[`examples/medical/analysis.R`](examples/medical/analysis.R) for the same
idea built on `R/`:

```r
source("R/load_all.R")
data_raw   <- import_demo()
data_clean <- clean_dataset(data_raw, factors = c("sex", "cp", "target"))
tests      <- run_statistical_tests(data_clean, c("age", "chol"), c("sex"), "target")
```

## Installation

| Tool | Why | Link |
|---|---|---|
| R (>= 4.1) | Runtime | <https://cran.r-project.org/> |
| RStudio (recommended) | IDE, integrates with `.Rproj` and `renv` | <https://posit.co/download/rstudio-desktop/> |
| Git | Version control | <https://git-scm.com/> |

```bash
git clone https://github.com/DEDJIABDOUL/r-data-template.git
cd r-data-template
```

```r
install.packages("renv")
renv::restore()   # installs the exact package versions in renv.lock
```

The template itself can also auto-install missing packages on first run
(`AUTO_INSTALL <- TRUE` in section 01) — see
[`docs/installation.md`](docs/installation.md) for the tradeoffs (this can be
slow or fragile on a cold machine; `renv::restore()` is the reliable path).

Full walkthrough: [`docs/installation.md`](docs/installation.md) ·
[`docs/getting_started.md`](docs/getting_started.md).

## Project structure

| Path | Description |
|---|---|
| [`templates/`](templates/) | The self-contained, single-file template (the main deliverable) |
| [`R/`](R/) | The same logic as ~80 documented, tested, composable functions |
| [`examples/`](examples/) | Three worked examples (medical, biological, genomic), each runnable end to end |
| [`data/`](data/) | Where your own raw/processed data lives (git-ignored, never committed) |
| [`results/`](results/) | Default output directory for your own analyses (git-ignored) |
| [`docs/`](docs/) | Full documentation (installation, configuration, statistics, ML, reproducibility, FAQ...) |
| [`documentation/`](documentation/) | Browsable HTML function reference (`index.html` + `style.css` + `figures/`) — every module/function with a code example, illustrated by the medical pipeline |
| [`vignettes/`](vignettes/) | Longer-form workflow write-ups |
| [`tests/`](tests/) | `testthat` unit tests for every function in `R/` |
| [`.github/`](.github/) | CI workflows, issue templates, PR template |

See [`docs/project_structure.md`](docs/project_structure.md) for the full
rationale behind this layout, including why `R/` is not an installable
package.

## Getting started

```
Pick a starting point
    ↓
templates/analyse_donnees_template.R  (single file)   OR   R/ + examples/  (composable)
    ↓
Edit section 01 (configuration) / write a short driver script
    ↓
Point DATA_SOURCE / import_*() at your data
    ↓
Enable the modules you need (RUN_* flags, or call the R/ functions you want)
    ↓
Run
    ↓
Inspect results/ (figures, tables, models, reports)
    ↓
Read docs/troubleshooting.md if something looks wrong
```

For a domain-specific walkthrough, start from the matching example:
[`examples/medical/`](examples/medical/) ·
[`examples/biological/`](examples/biological/) ·
[`examples/genomic/`](examples/genomic/).

## Documentation

The full documentation set lives in [`docs/`](docs/) — installation,
configuration reference, data import, preprocessing, EDA, statistics,
visualization, machine learning, medical/biological/genomic specifics,
survival analysis, reproducibility, troubleshooting and FAQ. Start at
[`docs/README.md`](docs/README.md).

For a browsable, per-function reference (signature + description + a
runnable example for every function in `R/`, illustrated end-to-end with the
medical pipeline's real output), open
[`documentation/index.html`](documentation/index.html) in a browser.

## Reproducibility

* `renv.lock` pins exact package versions (`renv::restore()` / `renv::snapshot()`).
* Every random process is seeded (`SEED` in the template config /
  `seed` arguments in `R/`).
* No absolute, machine-specific paths anywhere in the codebase.
* See [`docs/reproducibility.md`](docs/reproducibility.md) for the full
  checklist (also included as section 26 of the main template).

## Contributing

Contributions are welcome — see [`CONTRIBUTING.md`](CONTRIBUTING.md) for the
workflow, [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md) for community
expectations, and [`SECURITY.md`](SECURITY.md) to report a vulnerability
responsibly.

## License

[MIT](LICENSE) — see [`CITATION.cff`](CITATION.cff) if you use this template
in academic work.
