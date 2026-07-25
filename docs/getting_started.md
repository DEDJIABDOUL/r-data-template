# Getting Started

This walks a first-time user through one full run of the template, using the
built-in demo dataset (no data file of your own required).

## 1. Install dependencies

See [`installation.md`](installation.md). The short version:

```r
install.packages("renv")
renv::restore()
```

## 2. Run the template as-is

Open `templates/analyse_donnees_template.R` in RStudio (or run it with
`Rscript` from a terminal) without changing anything. Its default
configuration (section 01) is:

```r
DATA_SOURCE <- "demo"   # downloads the public UCI Heart Disease dataset
DATA_TYPE   <- "medical"
```

```bash
Rscript templates/analyse_donnees_template.R
```

This runs all 26 sections in order and writes to `results/`:

```
results/
├── figures/    ~20 PNGs (distributions, boxplots, ROC curve, forest plot, ...)
├── tables/     ~15 CSVs (QC report, descriptive stats, test results, odds ratios, ...)
├── models/     the fitted model (.rds) + a full session .RData
├── predictions/ predictions_<method>.csv
└── reports/    rapport_synthese.txt (plain-text summary) + a run log
```

If you're offline, `import_demo()` automatically falls back to a simulated
dataset with the same structure (`simulate_dataset()`) — the pipeline still
runs end to end.

## 3. Read the output

Start with `results/reports/rapport_synthese.txt` — it summarises the
dataset, which statistical associations were significant (after multiple-
testing correction), and the model's performance metrics, plus a "Limits and
caveats" section worth reading every time.

Then open a couple of figures, e.g. `results/figures/16_forest_plot_OR.png`
(adjusted odds ratios) and `results/figures/20_courbe_roc_logistic.png` (ROC
curve).

## 4. Adapt it to your own data

Edit **section 01** only (see [`configuration.md`](configuration.md) for
every parameter):

```r
PROJECT_NAME    <- "My_Study_2026"
DATA_TYPE       <- "clinical"        # medical | clinical | biological | genomic | omics | experimental
DATA_SOURCE     <- "csv"
DATA_FILE       <- "data/raw/my_cohort.csv"
TARGET_VARIABLE <- "outcome"
GROUP_VARIABLE  <- "treatment_arm"
```

Then, critically, **section 07.5** (type conversion) — this is the single
most common source of wrong results in the whole template:

```r
VARS_FACTOR  <- c("sex", "diagnosis", "outcome")   # your categorical columns
VARS_NUMERIC <- c("age", "biomarker_1")            # your numeric columns
```

A categorical variable coded `0`/`1`/`2` that is left untyped is silently
read as numeric by R, which will produce statistically meaningless test
results and models without ever raising an error. See
[`data_preprocessing.md`](data_preprocessing.md).

## 5. Prefer composing functions instead of editing a script?

Look at [`examples/medical/analysis.R`](../examples/medical/analysis.R) — a
15-step driver script built entirely on [`R/`](../R/):

```r
source("R/load_all.R")

data_raw   <- import_demo()
data_clean <- clean_dataset(data_raw, factors = c("sex", "cp", "target"))
data_clean <- handle_missing(data_clean, strategy = "median_mode")

tests <- run_statistical_tests(data_clean,
                               num_vars = c("age", "chol", "thalach"),
                               cat_vars = c("sex", "cp"),
                               group_var = "target")
```

Run all three worked examples:

```bash
Rscript examples/medical/analysis.R
Rscript examples/biological/analysis.R
Rscript examples/genomic/analysis.R
```

## Next steps

* [`configuration.md`](configuration.md) — every configurable parameter.
* [`project_structure.md`](project_structure.md) — why the repo is laid out
  this way.
* [`statistics.md`](statistics.md) / [`machine_learning.md`](machine_learning.md)
  — the methodology behind the automated choices.
* [`troubleshooting.md`](troubleshooting.md) — if something errors out.
