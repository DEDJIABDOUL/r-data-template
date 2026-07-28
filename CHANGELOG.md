# Changelog

All notable changes to this project are documented in this file. The format
follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this
project follows [Semantic Versioning](https://semver.org/) starting with the
first tagged release, `v1.0.1`.

## [Unreleased]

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
