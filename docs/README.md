# Documentation Index

> Looking for a per-function reference with runnable code examples instead of
> conceptual/methodological guidance? See
> [`documentation/index.html`](../documentation/index.html) (open directly in
> a browser) — every module and function in `R/`, illustrated end-to-end with
> the medical pipeline's real output.

| Topic | Read when... |
|---|---|
| [installation.md](installation.md) | Setting up R, RStudio, Git and package dependencies for the first time |
| [getting_started.md](getting_started.md) | Running your first analysis with this template |
| [project_structure.md](project_structure.md) | Understanding why the repository is laid out this way |
| [configuration.md](configuration.md) | Looking up every configurable parameter and its default |
| [data_import.md](data_import.md) | Connecting to CSV, Excel, RDS or a SQL database, and combining several sources |
| [pipeline_resilience.md](pipeline_resilience.md) | Isolating step failures, checkpointing/resuming a long script, or moving to `targets` |
| [data_preprocessing.md](data_preprocessing.md) | Cleaning, missing data, outliers, transformations |
| [exploratory_data_analysis.md](exploratory_data_analysis.md) | Auto-generated EDA plots |
| [statistics.md](statistics.md) | How tests are selected, effect sizes, multiple-testing correction |
| [visualization.md](visualization.md) | The `ggplot2`/`patchwork` conventions used throughout |
| [machine_learning.md](machine_learning.md) | Training, cross-validating and evaluating predictive models |
| [medical_data.md](medical_data.md) | Clinical-workflow specifics and limitations |
| [biological_data.md](biological_data.md) | Experimental-workflow specifics |
| [genomic_data.md](genomic_data.md) | Omics-specific pipeline (filtering, DE, FDR) |
| [survival_analysis.md](survival_analysis.md) | Kaplan-Meier / Cox models |
| [reproducibility.md](reproducibility.md) | `renv`, seeding, session info, Git hygiene |
| [troubleshooting.md](troubleshooting.md) | Fixing a specific error message |
| [faq.md](faq.md) | Quick answers to common questions |

Every page describes only what is actually implemented in
[`templates/analyse_donnees_template.R`](../templates/analyse_donnees_template.R)
and [`R/`](../R/). Anything not yet built is explicitly marked **Planned** or
**Not yet implemented** rather than described as if it existed.
