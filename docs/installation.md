# Installation

## 1. R

Install R >= 4.1 from <https://cran.r-project.org/>. This template was
developed and tested against R 4.6. Check your version:

```r
R.version.string
```

## 2. RStudio (recommended, optional)

RStudio is not required — everything here runs with plain `Rscript` — but it
integrates well with `.Rproj` files and `renv`. Download from
<https://posit.co/download/rstudio-desktop/>.

## 3. Git

Needed to clone the repository and for version control in general:
<https://git-scm.com/>.

```bash
git --version
```

## 4. Clone the repository

```bash
git clone https://github.com/DEDJIABDOUL/r-data-template.git
cd r-data-template
```

## 5. Install R package dependencies

Two options, in order of preference:

### Option A — `renv::restore()` (recommended)

Reproduces the exact package versions this template was developed against
(see [`reproducibility.md`](reproducibility.md)):

```r
install.packages("renv")
renv::restore()
```

### Option B — let the template auto-install what it needs

Section 02 of `templates/analyse_donnees_template.R` checks every package
with `requireNamespace()` and installs only what's missing
(`AUTO_INSTALL <- TRUE` by default), via [`R/packages.R`](../R/packages.R)'s
`ensure_packages()`.

```r
# Minimal core set, installed manually ahead of time if you prefer:
install.packages(c("dplyr", "tidyr", "readr", "stringr", "purrr", "tibble",
                   "janitor", "ggplot2", "scales", "patchwork", "RColorBrewer",
                   "rstatix", "broom", "car", "caret", "pROC", "survival",
                   "survminer", "readxl", "DBI", "knitr"))

# Bioconductor, only if you will run the genomics module (RUN_OMICS <- TRUE):
install.packages("BiocManager")
BiocManager::install("limma")
```

**Caveat observed in practice:** a cold install of `AUTO_INSTALL <- TRUE` can
be slow or fragile — some CRAN mirrors resolve a package's dependency tree to
much heavier packages than you'd expect (e.g. a spatial or Bayesian-modelling
stack pulled in transitively), which can turn a "quick first run" into a very
long compile. If a first run seems to hang on package installation, check the
console output to see what's being built, and consider `renv::restore()`
instead, or pre-installing binaries for your platform.

> `effectsize` is deliberately **not** in the default package list — this
> template computes Cohen's d and eta-squared directly with base R
> (see [`R/statistics.R`](../R/statistics.R)) and does not call `effectsize::`
> anywhere. It was removed after we observed it pulling in a very large
> transitive dependency chain (a full Bayesian-modelling toolchain) on some
> mirrors. Add it back explicitly if you need its extra functionality.

> `knitr` was already an incidental dependency (it builds
> `vignettes/introduction.Rmd`), but is now used directly by
> [`print_table()`](../R/utils.R) (`R/utils.R`) for readable console table
> output — see [`docs/statistics.md`](statistics.md#printing-tables-in-the-console).
> Without it, `print_table()` falls back to `print(x, row.names = FALSE)`.

## 6. Verify the install

```r
source("R/load_all.R")
df <- simulate_dataset(50)
print(detect_var_types(df))
```

Or run the full template against the built-in demo dataset:

```bash
Rscript templates/analyse_donnees_template.R
```

This should populate `results/` with figures, tables, a fitted model and a
summary report.

## Troubleshooting

See [`troubleshooting.md`](troubleshooting.md) for common installation
errors (package not found, compiler missing, SQL driver issues, encoding).
