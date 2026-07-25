# Changelog

All notable changes to this project are documented in this file. The format
follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this
project intends to follow [Semantic Versioning](https://semver.org/) once a
first tagged release is made (see the "Next steps" in the project's report /
README for how to cut `v0.1.0`).

## [Unreleased]

### Added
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
