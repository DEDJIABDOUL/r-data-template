# Changelog

All notable changes to this project are documented in this file. The format
follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this
project follows [Semantic Versioning](https://semver.org/) starting with the
first tagged release, `v1.0.1`.

## [Unreleased]

### Added
- `print_table()` (`R/utils.R`): prints a data frame as a clean, aligned
  console table via `knitr::kable(format = "simple")` — the plain-text
  table layout meant for terminal output, not `kable()`'s Markdown-pipe
  default meant for a rendered document — falling back to
  `print(x, row.names = FALSE)` when `knitr` isn't installed. `knitr` was
  already an incidental dependency (it builds
  `vignettes/introduction.Rmd`) but is now declared explicitly under
  `package_groups()$reporting` (`R/packages.R`). Wired into
  `examples/medical/analysis.R` and `examples/biological/analysis.R` for
  the statistical-tests, outliers, QC and model-metrics tables. See
  [`docs/statistics.md`](docs/statistics.md#printing-tables-in-the-console).
- Six new plotting functions, closing gaps identified while comparing this
  project's genomic/clinical visualisations against common practice in
  published papers:
  - `plot_ma()`, `plot_pvalue_histogram()` (`R/genomic_analysis.R`): a
    volcano plot alone cannot show whether significant genes are
    concentrated among weakly-expressed features (MA-plot), or whether the
    underlying statistical model looks well-specified (p-value histogram —
    should be near-uniform with a spike near 0). `differential_expression()`
    now also returns `AveExpr` on its no-limma fallback path (previously
    only the `limma` path provided it), so `plot_ma()` works either way.
    Wired into `examples/genomic/analysis.R`. See
    [`docs/genomic_data.md`](docs/genomic_data.md).
  - `brier_score()`, `plot_calibration()` (`R/model_evaluation.R`): AUC/ROC
    measure discrimination only: a model can rank patients correctly while
    reporting systematically over/under-confident probabilities. The Brier
    score is now included in `evaluate_classification()$metrics`, and
    `plot_calibration()` bins predictions by predicted probability against
    the observed event rate, with the diagonal as the perfect-calibration
    reference (required alongside ROC/AUC by the TRIPOD reporting
    guideline for clinical prediction models). Wired into
    `examples/medical/analysis.R`. See
    [`docs/machine_learning.md`](docs/machine_learning.md).
  - `plot_bland_altman()`, `plot_waterfall()`, `plot_swimmer()`
    (`R/visualization.R`): general-purpose method-agreement plot (are two
    measurement methods interchangeable, not just correlated?) and the two
    standard oncology-trial figures for tumour response (magnitude and
    timing/duration respectively). See
    [`docs/visualization.md`](docs/visualization.md).
- `generate_report_pdf()` (`R/export.R`): PDF counterpart of
  `generate_report()` — the same summary content (now built once, by the
  shared internal `.build_report_sections()`, so the two formats cannot
  drift apart) plus the analysis's key `ggplot` figures embedded as full
  pages. Uses only `grDevices`/`graphics` (no `rmarkdown`/pandoc/LaTeX), so
  it needs nothing beyond what every plotting function already requires.
  Wired into all three `examples/*/analysis.R`. See
  [`docs/reproducibility.md`](docs/reproducibility.md).
- `test_numeric_by_group()`/`run_statistical_tests()`: a `note` column that
  surfaces any non-obvious automated decision instead of leaving it silent
  — a zero-variance group, a sample too large for Shapiro-Wilk, or a
  Cramer's V computed under small expected counts. New
  `large_n_parametric` argument (default `TRUE`): a group larger than 5000
  observations (where Shapiro-Wilk no longer applies) is now assumed
  normal via the Central Limit Theorem instead of silently defaulting to a
  non-parametric test solely because the test is inapplicable at that
  sample size. See [`docs/statistics.md`](docs/statistics.md).
- `tests/testthat/test-export.R`, `tests/testthat/test-model_evaluation.R`:
  first direct test coverage for `generate_report()`/`generate_report_pdf()`
  and `evaluate_regression()` (previously untested).

### Fixed
- **`check_normality()` crashed the entire statistical-tests batch on a
  single zero-variance group.** `stats::shapiro.test()` errors ("all 'x'
  values are identical") instead of returning a p-value on constant input
  — a realistic case in biology/medicine (a biomarker below the detection
  limit for an entire arm, a dose fixed at 0 in a placebo arm). Uncaught,
  this propagated out of `test_numeric_by_group()` and aborted
  `run_statistical_tests()` for every variable, not just the offending one.
  Fixed in both `R/statistics.R` and the equivalent code in
  `templates/analyse_donnees_template.R` (section 14.1): a constant vector
  now returns `NA` (normality undefined, not rejected), with a `tryCatch()`
  as defense in depth.
- **The single-file template silently inverted AUC/ROC direction as soon as
  `CLASSE_POSITIVE` was customised** (section 19, `pROC::roc()`). The
  underlying bug — deriving `levels` from the factor's own alphabetical
  order instead of from the chosen positive class — was already fixed in
  `R/model_evaluation.R` (see the `v1.0.1` entry above) but never
  backported to the template, which still used the pre-fix pattern. Since
  `CLASSE_POSITIVE` only ever equalled the alphabetically-second level by
  construction, the bug was latent until a user followed the template's own
  `>>> A ADAPTER` instruction to customise it: with a target coded
  `"Death"`/`"Survival"`, a genuinely excellent model (AUC = 0.85) was
  reported as AUC = 0.15. Fixed by deriving `levels = c(negative,
  CLASSE_POSITIVE)`, matching `R/model_evaluation.R`.
- **`run_pca()`/`run_kmeans()`/`plot_kmeans_elbow()` crashed on any
  constant (zero-variance) column** — `stats::prcomp(scale. = TRUE)` errors
  outright, and `scale()` silently turns it into `NaN`, which then makes
  `stats::kmeans()` fail with an opaque "NA/NaN/Inf in foreign function
  call" that points at no identifiable cause. Both `R/dimensionality_reduction.R`
  and the equivalent code in `templates/analyse_donnees_template.R`
  (section 17) now drop constant columns first, with a `message()` naming
  them — mirroring the `variance > 0` filter already applied to omics data
  in `filter_low_expression()`.
- **`evaluate_regression()`'s MAPE became `Inf` on a single `observe == 0`**
  (a delta or biomarker at baseline, common in biology), silently
  contaminating the whole metrics table. Now excludes those rows from the
  MAPE calculation specifically (RMSE/MAE/R2 unaffected) and raises a
  `warning()` naming how many rows were excluded; `NA` if every observed
  value is `0`. Fixed in both `R/model_evaluation.R` and the template
  (section 19).
- **`describe_numeric()`'s `cv_pct` produced nonsensical values (e.g.
  `-374%`) for any variable whose mean is at or below zero** (deltas,
  log-ratios, change scores — common in biology), silently included in
  every descriptive ("Table 1") output. The coefficient of variation is
  only meaningful for ratio-scale, strictly positive quantities; `cv_pct`
  is now `NA` when the mean isn't strictly positive. Fixed in both
  `R/statistics.R` and the template (section 12.1).
- **`test_categorical_association()`'s Cramer's V used the same chi-squared
  statistic regardless of whether Fisher's exact test was used** because
  expected counts were too small for the chi-squared approximation —
  exactly the regime where that approximation is least reliable. V is now
  always computed from the *uncorrected* chi-squared statistic (Yates'
  continuity correction is p-value-specific, not part of the effect-size
  formula) and flagged via the new `note` column when Fisher's test was
  used, instead of being reported with unwarranted confidence.
- **`fit_logistic_model(select_aic = TRUE)` could compare AIC values
  computed on different samples.** `stats::step()` compares the AIC of
  models with different covariates; if those covariates have
  non-overlapping missingness, `glm()`'s default complete-case handling
  silently refits each candidate on a *different* subset — dropping a
  genuinely relevant predictor can look artificially better simply because
  doing so recovers the rows only it was missing on (see `?step`).
  `fit_logistic_model()` now restricts to one common complete-case subset
  (`target_var` + `predictors`) up front, with a `message()` when rows are
  dropped, so every candidate model in the search is fit on the same N.

## [1.0.1] - 2026-07-28

### Added
- `documentation/index.html` (+ `style.css`, `figures/`): a browsable,
  self-contained HTML reference of every module and function in `R/` —
  signature, description and a runnable code example each, organised in
  pipeline order and illustrated end-to-end with the real output of the
  medical example (UCI Heart Disease). Linked from `README.md` and
  `docs/README.md`.
- `import_multi()` (`R/import.R`): import and combine several sources in one
  call, either by stacking rows (`mode = "bind_rows"`, e.g. multiple
  centres/waves) or by joining on a common key (`mode = "full_join"`, e.g.
  clinical + genomic data for the same subjects). Reports every column
  missing from a source, or present everywhere with an inconsistent type,
  before the combined data is used downstream. See
  [`docs/data_import.md`](docs/data_import.md).
- `R/pipeline.R`: `run_step()` and `pipeline_status()` — wrap a pipeline
  stage to isolate its errors (log and continue instead of stopping the
  whole script) and optionally checkpoint its result to disk so a re-run
  after fixing a later bug does not recompute earlier stages. See
  [`docs/pipeline_resilience.md`](docs/pipeline_resilience.md) (also covers
  the `targets` package as a heavier-duty alternative for larger,
  branching pipelines).
- `create_project_dirs()` now also creates/returns a `checkpoints`
  subdirectory, for use with `run_step()`.
- Four new chart functions inspired by
  [r-graph-gallery.com](https://r-graph-gallery.com/): `plot_ridgeline()`,
  `plot_lollipop()` and `plot_dumbbell()` (`R/visualization.R`), and
  `plot_manhattan()` (`R/genomic_analysis.R`, complements `plot_volcano()`).
- `tests/testthat/test-survival_analysis.R`: first test coverage for
  `fit_kaplan_meier()`, `fit_cox_model()` and `check_proportional_hazards()`
  (previously untested), including a known-hazard-direction simulation for
  the Cox model.
- `tests/testthat/test-machine_learning.R`: first direct test coverage for
  `train_ml_model()`/`evaluate_classification()` (previously exercised only
  indirectly), covering the `positive_class` fixes above.
- `randomForest`, `kernlab`, `xgboost` (the `random_forest`/`svm`/`xgboost`
  `train_ml_model()` backends) and `ggridges` are now pinned in
  `renv.lock` via `renv::record()` — previously installed on demand outside
  of renv's control, so `renv::restore()` alone could not reproduce the
  exact version used for those methods.
- Restructured the repository from a single template file + guide into a
  full project layout: `templates/`, `R/` (19 modules, ~80 documented,
  tested functions), `examples/` (medical, biological, genomic), `docs/`
  (18 pages), `tests/testthat/` (119 tests), `vignettes/introduction.Rmd`.
- `renv.lock` for reproducible package versions.
- GitHub project scaffolding: issue templates, PR template, CI workflows
  (`R-CMD-check.yml`, `lint.yml`), `dependabot.yml`.
- `LICENSE` (MIT), `CITATION.cff`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`,
  `SECURITY.md`.

### Fixed
- **`train_ml_model()` silently picked the wrong "positive" class.**
  `positive_class` was hard-coded to `levels(y)[2]` — for a target coded
  e.g. `"Alive"`/`"Dead"`, that alphabetically picks `"Alive"` as positive,
  inverting sensitivity/specificity/ROC direction with no error or warning.
  `train_ml_model()` now takes an explicit `positive_class` argument
  (validated against the actual factor levels) and prints a `message()`
  naming the class it defaults to whenever `positive_class` is left `NULL`,
  so the assumption is never silent. See
  [`docs/machine_learning.md`](docs/machine_learning.md).
- **`evaluate_classification()` had the same bug independently.** Even when
  called with the correct `positive_class`, `pROC::roc(levels = ...)` used
  `levels(predictions$observe)` directly — i.e. the factor's own
  (alphabetical) level order — instead of ordering `c(negative, positive)`
  from the `positive_class` argument it was given. Caught by a regression
  test that deliberately used a target whose intended positive class
  ("Malade") sorts *before* the negative one ("Sain"): AUC came out as
  `0.2` (exactly `1 - true AUC`) before the fix, `0.8` after.
- `test_numeric_by_group()` (and the equivalent code in
  `templates/analyse_donnees_template.R`, section 14.2): as of R >= 4.6,
  `t.test.formula()`/`wilcox.test.formula()` reject the `paired` argument
  entirely when passed through the `x ~ g` formula interface, even when
  `paired = FALSE`, raising `"cannot use 'paired' in formula method"`.
  Fixed by splitting groups and calling the `x =`/`y =` vector form instead.
- Template section 09 (outlier boxplots): `VARS$numeric` was computed once
  in section 05 from `data_raw`, before section 07's explicit type
  conversion. A variable converted to a factor during cleaning (e.g. `cp`
  in the bundled demo dataset) remained listed as numeric, causing
  `tidyr::pivot_longer()` to fail when combining a numeric and a factor
  column. Fixed by recomputing `VARS <- detect_var_types(data_clean)` right
  after cleaning.
- `geom_errorbarh()`, deprecated in ggplot2 >= 4.0, replaced with
  `geom_errorbar(orientation = "y")` in the odds-ratio forest plot (template
  section 16 and `R/multivariate.R::plot_forest_or()`).
- `R/utils.R::create_project_dirs()` unconditionally created `data/raw` and
  `data/processed` relative to the current working directory, regardless of
  the `output_dir` argument — calling it from `tests/testthat/` (working
  directory set by `testthat`) silently created a stray
  `tests/testthat/data/` tree. Fixed by scoping the function to the results
  tree only; input-data directories are a separate, fixed concern (see
  `data/README.md`).

### Changed
- Removed `effectsize` from the default auto-installed package list
  (`pkg_stats` in the template, `package_groups()$stats` in
  `R/packages.R`). It was never actually called anywhere in the codebase
  (Cohen's d and eta-squared are computed directly with base R), and on
  some CRAN mirrors it pulls a very large, slow-to-build transitive
  dependency chain. See `docs/installation.md`.

## [0.1.0] - Unreleased

Initial version of `templates/analyse_donnees_template.R`: a single-file,
26-section, ~2,900-line canvas for medical/clinical/biological/genomic data
analysis.
