# FAQ

**Should I edit `templates/analyse_donnees_template.R` or use `R/`?**
Either. The template is the fastest path for a one-off analysis (copy,
edit section 01, run). `R/` is better if you're writing a longer driver
script, want unit-tested pieces, or are integrating this into a larger
project. See [`project_structure.md`](project_structure.md).

**Why isn't `R/` an installable package (`library(...)`)?**
By design — see the dedicated section in
[`project_structure.md`](project_structure.md). Short version: the actual
usage pattern (`source("R/load_all.R")`) doesn't need `DESCRIPTION`/
`NAMESPACE`/`R CMD check` overhead. **Planned**: if this project grows into
something people install from GitHub/CRAN, converting `R/` into a real
package is a reasonable next step (the roxygen2 comments are already
written for every function, so `roxygen2::roxygenise()` would generate
`NAMESPACE`/`man/` largely for free).

**Can I use this with data other than medical/clinical?**
Yes — `DATA_TYPE` also supports `"biological"`, `"genomic"`, `"omics"`,
`"experimental"`, and a `"generic"` fallback that runs the same core
pipeline (cleaning, EDA, statistics, ML) without domain-specific defaults.

**Does this support cloud storage (S3, GCS, ...) or a REST API as a data
source?**
**Not yet implemented.** The `import_data()` dispatcher is designed to make
adding a new source straightforward (write `import_xxx()`, add a `switch()`
case) — see [`data_import.md`](data_import.md) — but no cloud connector
ships in this repository today.

**Why did `effectsize` get removed from the default package list?**
It's never actually called — Cohen's d and eta-squared are computed
directly with base R — and on some CRAN mirrors it pulls in a very heavy,
slow-to-build transitive dependency chain. See the note in
[`installation.md`](installation.md).

**Is the machine learning pipeline "AutoML"?**
No. `train_ml_model()` trains and cross-validates *one* algorithm you
choose (`ML_METHOD`); it does not search across algorithms or
hyperparameters beyond `caret`'s `tuneLength` grid for the chosen method.
Comparing several algorithms is a documented manual pattern, not an
automated feature — see [`machine_learning.md`](machine_learning.md).

**Can this template diagnose patients / make clinical decisions?**
No — see the disclaimer in [`medical_data.md`](medical_data.md) and the
README. It is a research and educational tool.

**Where do I report a bug or request a feature?**
[`.github/ISSUE_TEMPLATE/`](../.github/ISSUE_TEMPLATE/) — bug report,
feature request, or documentation issue templates. See
[`CONTRIBUTING.md`](../CONTRIBUTING.md) for the full workflow.

**Where do I report a security issue (e.g. a way to leak credentials)?**
See [`SECURITY.md`](../SECURITY.md) — please do not open a public issue for
a security vulnerability.

**What license is this under, and can I use it commercially?**
MIT — see [`LICENSE`](../LICENSE). Yes, commercial use is permitted under
MIT's terms (attribution required, no warranty).

**How do I cite this template in a paper?**
See [`CITATION.cff`](../CITATION.cff).
