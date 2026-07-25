# Configuration Reference

Every parameter below lives in **section 01** of
[`templates/analyse_donnees_template.R`](../templates/analyse_donnees_template.R),
and has an identical default in [`R/config.R`](../R/config.R)'s
`default_config()` for use from `R/`-based scripts.

## Project identity

| Name | Type | Default | Description |
|---|---|---|---|
| `PROJECT_NAME` | string | `"Mon_Projet"` | Used in file names, plot captions, the report header |
| `PROJECT_AUTHOR` | string | `"Prenom NOM"` | Report header only |

## Data source

| Name | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `DATA_TYPE` | string | `"medical"` | `medical`, `clinical`, `biological`, `genomic`, `omics`, `experimental`, `generic` | Drives automatic module activation (section 03) |
| `DATA_SOURCE` | string | `"demo"` | `csv`, `excel`, `sql`, `rds`, `demo` | Which `import_*()` function is called |
| `DATA_FILE` | string | `"data/raw/dataset.csv"` | any path | Used by csv/excel/rds sources |
| `EXCEL_SHEET` | string/int | `1` | sheet name or index | Excel only |
| `CSV_SEP` | string | `","` | `","`, `";"`, `"\t"` | Field separator |
| `CSV_DEC` | string | `"."` | `"."`, `","` | Decimal mark |
| `NA_STRINGS` | char vector | `c("", "NA", "N/A", "?", "-", "999", "missing")` | any strings | Values treated as missing at import time |

## Key variables

Set to `NULL` when a variable does not exist in your dataset.

| Name | Description |
|---|---|
| `TARGET_VARIABLE` | Outcome / variable to explain |
| `GROUP_VARIABLE` | Grouping variable used in comparisons |
| `ID_VARIABLE` | Patient/sample identifier — always excluded from models |
| `TIME_VARIABLE` | Survival: follow-up time |
| `EVENT_VARIABLE` | Survival: event indicator (0/1) |
| `EXCLUDE_FROM_MODEL` | Character vector of columns never entered into a model (identifiers, redundant derived variables, or anything measured *after* the outcome — including one would leak information and inflate performance) |

## Modelling

| Name | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `PROBLEM_TYPE` | string | `"classification"` | `classification`, `regression`, `none` | Learning task |
| `ML_METHOD` | string | `"logistic"` | `logistic`, `linear`, `random_forest`, `svm`, `knn`, `xgboost` | Algorithm, mapped to a `caret` method in [`R/machine_learning.R`](../R/machine_learning.R)'s `ml_method_map()` |
| `TRAIN_RATIO` | numeric | `0.80` | `0`–`1` | Train/test split proportion |
| `CV_FOLDS` | integer | `5` | `>= 2` | Cross-validation folds |
| `CV_REPEATS` | integer | `1` | `>= 1` | `> 1` switches `caret::trainControl()` to `"repeatedcv"` |
| `CLASS_THRESHOLD` | numeric | `0.50` | `0`–`1` | Decision threshold; lower it to favour sensitivity |

## Statistics

| Name | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `ALPHA` | numeric | `0.05` | `0`–`1` | Significance threshold |
| `P_ADJUST_METHOD` | string | `"BH"` | `"BH"`, `"bonferroni"`, `"holm"`, `"none"` | Passed to `stats::p.adjust()` |
| `NORMALITY_TEST` | logical | `TRUE` | | Whether Shapiro-Wilk gates the t-test/ANOVA vs. Mann-Whitney/Kruskal-Wallis choice |
| `PAIRED_TESTS` | logical | `FALSE` | | Use paired t-test/Wilcoxon signed-rank instead of independent-sample tests |

## Output

| Name | Type | Default | Description |
|---|---|---|---|
| `OUTPUT_DIR` | string | `"results"` | Root output directory |
| `FIG_WIDTH`, `FIG_HEIGHT` | numeric | `9`, `6` | Figure size in inches |
| `FIG_DPI` | integer | `300` | 300 = publication quality |
| `FIG_FORMAT` | string | `"png"` | `png`, `pdf`, `tiff`, `svg` |
| `SAVE_FIGURES`, `SAVE_TABLES` | logical | `TRUE` | Toggle disk writes |

## Reproducibility

| Name | Type | Default | Description |
|---|---|---|---|
| `SEED` | integer | `123` | Random seed — do not change mid-analysis |
| `AUTO_INSTALL` | logical | `TRUE` | Auto-install missing packages (see the caveat in [`installation.md`](installation.md)) |
| `CRAN_MIRROR` | string | `"https://cloud.r-project.org"` | |
| `VERBOSE` | logical | `TRUE` | Console progress messages |

## Module toggles (section 01bis)

Each is `TRUE`/`FALSE`. Some are adjusted automatically from `DATA_TYPE`,
`TIME_VARIABLE`/`EVENT_VARIABLE` (see section 03 of the template):

```r
RUN_QC, RUN_CLEANING, RUN_MISSING, RUN_OUTLIERS, RUN_EDA, RUN_DESCRIPTIVE,
RUN_PLOTS, RUN_TESTS, RUN_CORRELATION, RUN_MULTIVARIATE, RUN_DIMRED,
RUN_ML, RUN_SURVIVAL, RUN_OMICS, RUN_EXPORT
```

Every module is additionally guarded by `has_pkg()` at the point of use, so
disabling a module or missing an optional package skips that section instead
of crashing the whole run.
