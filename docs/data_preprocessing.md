# Data Preprocessing

Transformation chain used throughout the project (never skip a step by
overwriting an earlier object):

```
data_raw  →  data_clean  →  data_trans  →  data_final
(raw)         (cleaned)      (transformed)  (analysis-ready)
```

## Cleaning ([`R/cleaning.R`](../R/cleaning.R))

```r
data_clean <- clean_dataset(data_raw,
  factors  = c("sex", "diagnosis"),
  numerics = c("age", "biomarker_1"),
  dates    = c("visit_date"),
  drop_constant = qc$constantes$variable[qc$constantes$statut == "CONSTANTE"]
)
```

Applies, in order: column-name standardisation (`janitor::clean_names()`),
duplicate-row removal, whitespace trimming on character columns, and
explicit type conversion (`convert_types()`).

**Why explicit typing matters:** a categorical variable coded `0`/`1`/`2` is
read by R as numeric unless told otherwise. Left untyped, it silently
corrupts every downstream statistical test and model — no error is raised.
This is the single most important manual step when adapting the template to
a new dataset (template section 07.5 / `VARS_FACTOR`, `VARS_NUMERIC`,
`VARS_DATE`).

### Safe factor recoding

```r
data_clean$sex <- recode_safe(data_clean$sex, c("0" = "Female", "1" = "Male"))
```

Prefer `recode_safe()` over `levels(x) <- c(...)`: the latter reassigns
levels in whatever alphanumeric order they currently happen to be in, and
can silently invert group labels without any warning.

## Missing data ([`R/missing_data.R`](../R/missing_data.R))

```r
summarise_missing(data_clean)
data_clean <- handle_missing(data_clean, strategy = "median_mode")
```

| Mechanism | Meaning | Recommended handling |
|---|---|---|
| MCAR (missing completely at random) | Missingness unrelated to any variable | Dropping rows is acceptable |
| MAR (missing at random, conditional on observed data) | | Imputation recommended |
| MNAR (missing not at random) | Missingness depends on the unobserved value itself | Requires dedicated modelling |

Strategies (`strategy =`):

* `"none"` — leave `NA`s untouched.
* `"drop_rows"` — listwise deletion. Simplest, but **introduces selection
  bias** if missingness isn't MCAR — never do this silently.
* `"drop_cols"` — drop columns above `col_threshold` proportion missing.
* `"median_mode"` — single imputation (median for numeric, mode for
  categorical). Simple, but understates uncertainty.
* `"mice"` — multiple imputation by chained equations. Falls back to
  `median_mode` with a warning if the `mice` package isn't installed. Only
  the first completed dataset is returned by `handle_missing()`; for a
  rigorous inferential analysis, use `mice::mice()` directly and pool
  estimates across all `m` imputations (`mice::pool()`) rather than picking
  one.

## Outliers ([`R/outliers.R`](../R/outliers.R))

```r
detect_outliers(data_clean, method = "iqr")       # Tukey's rule
detect_outliers(data_clean, method = "zscore")    # |z| > 3
detect_outliers(data_clean, method = "robust")    # MAD-based, insensitive to extremes
```

**An extreme value is not necessarily an error.** In biology and medicine it
can be the most scientifically interesting observation in the dataset. Only
remove a value when it is physiologically impossible (see
`quality_control()`'s `bounds` argument) or a documented data-entry error.
Prefer `winsorize()` (caps at a percentile) over deletion when you need to
limit influence but preserve sample size:

```r
data_clean$chol <- winsorize(data_clean$chol, p = 0.01)
```

## Transformation ([`R/transformation.R`](../R/transformation.R))

```r
data_trans$age_class <- discretize_numeric(data_trans$age)          # age bands
data_trans$chol_log  <- log_transform(data_trans$chol)               # right-skewed data
```

Global centring/scaling for machine learning is **intentionally not done
here** — it happens inside the `caret` training pipeline (see
[`machine_learning.md`](machine_learning.md)), so scaling parameters are
learned on the training fold only and never leak information from the test
set.
