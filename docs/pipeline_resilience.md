# Pipeline Resilience

A plain sequential R script (`templates/analyse_donnees_template.R`, or any
script built on `R/`) stops entirely the moment one section raises an
error — a typo in section 18 (machine learning) throws away the completed
sections 05-17 and forces a full re-run from the top. This page covers two
ways to avoid that, from lightest to heaviest.

## 1. `run_step()` + checkpointing (built into this repository)

[`R/pipeline.R`](../R/pipeline.R) provides `run_step()`: wrap each stage in
it instead of calling it directly.

```r
dirs <- create_project_dirs("results")   # now includes dirs$checkpoints

data_raw   <- run_step("import",  import_data("demo"), checkpoint_dir = dirs$checkpoints)
data_clean <- run_step("cleaning", clean_dataset(data_raw), checkpoint_dir = dirs$checkpoints)
pca        <- run_step("pca", run_pca(data_clean[, vt$numeric]), checkpoint_dir = dirs$checkpoints)

pipeline_status()   # step | status (ok / failed / skipped_cached) | message | horodatage
```

What this buys you:

* **Error isolation** — if `cleaning` throws, `run_step()` logs it via
  [`log_msg()`](../R/utils.R), returns `NULL`, and the script keeps going to
  `pca` (which will itself fail cleanly or skip, depending on how it uses
  `data_clean`) instead of halting the whole session.
* **Checkpointing** — each step's result is saved to
  `<checkpoint_dir>/<name>.rds`. Re-running the script after fixing a bug in
  section 20 reloads `import`, `cleaning` and `pca` instantly from disk
  instead of recomputing them; pass `overwrite = TRUE` to force a step to
  recompute.
* **A status report** — [`pipeline_status()`](../R/pipeline.R) returns every
  step's outcome for the current R session, so `generate_report()` (or you,
  interactively) can show exactly what ran, what was skipped, and what
  failed and why.

Limitations, by design (see the function's `@return` docs): a step that
legitimately returns `NULL` is indistinguishable from a failed one and is
never checkpointed; there is no dependency graph — steps run in the order
you write them, and `run_step()` does not know that `pca` depends on
`cleaning`'s output (that dependency lives in your R code, as with any
normal script).

## 2. The `targets` package (for larger, branching pipelines)

If a project grows into many interdependent stages — some reusable across
analyses, some that should run in parallel because they don't depend on
each other, or you want a visual dependency graph and confidence that nothing
depends on stale output — reach for
[`targets`](https://books.ropensci.org/targets/) instead. It formalises the
same idea as `run_step()` (skip what already succeeded and is unchanged) but
with a real dependency graph rather than a flat, ordered list of named
steps, and its cache invalidates itself automatically when the code or data
a step depends on changes (`run_step()`'s checkpoints do not: you must pass
`overwrite = TRUE` yourself).

`targets` is **not** a dependency of this repository (not in `renv.lock`,
not exercised by CI) — this is a documented option, not a built-in one.
Install it yourself (`install.packages("targets")`) if you choose this
route, and add it to your own `renv.lock` with `renv::snapshot()`.

```r
# _targets.R, at the project root
library(targets)
tar_option_set(packages = character(0))  # R/ functions are source()-d below, not a package
source("R/load_all.R")

list(
  tar_target(data_raw,   import_data("demo")),
  tar_target(data_clean, clean_dataset(data_raw)),
  tar_target(vt,         detect_var_types(data_clean)),
  tar_target(pca,        run_pca(data_clean[, vt$numeric]))
)
```

```r
targets::tar_make()          # runs only what's missing or out of date
targets::tar_visnetwork()    # visualise the dependency graph and its status
targets::tar_read(pca)       # read a target's cached result
```

Rule of thumb: start with `run_step()` (already available, zero extra
dependency). Move to `targets` once you have enough branching, reusable
sub-pipelines, or collaborators that a real dependency graph pays for
itself.
