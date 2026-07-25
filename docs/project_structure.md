# Project Structure

```
r-data-template/
├── README.md                    Entry point
├── LICENSE                      MIT
├── CITATION.cff                 How to cite this template
├── CONTRIBUTING.md
├── CODE_OF_CONDUCT.md
├── CHANGELOG.md
├── SECURITY.md
├── .gitignore
├── .Rprofile
├── .lintr
├── renv.lock                    Pinned package versions
│
├── templates/
│   ├── analyse_donnees_template.R   The single-file, self-contained template
│   └── README.md                    Its detailed usage guide (French, matches the code's language)
│
├── R/                            ~80 documented, tested, composable functions
│   ├── load_all.R                 source()s every module below, in order
│   ├── utils.R, config.R, packages.R
│   ├── import.R, quality_control.R, cleaning.R, missing_data.R, outliers.R, transformation.R
│   ├── eda.R, statistics.R, visualization.R
│   ├── multivariate.R, dimensionality_reduction.R
│   ├── machine_learning.R, model_evaluation.R
│   ├── survival_analysis.R, genomic_analysis.R
│   └── export.R
│
├── examples/
│   ├── medical/      analysis.R + README.md + results/  (UCI Heart Disease)
│   ├── biological/   analysis.R + README.md + results/  (simulated experiment)
│   └── genomic/      analysis.R + README.md + results/  (simulated expression matrix)
│
├── data/
│   ├── README.md      Where your data goes, and why it isn't committed
│   ├── raw/            (git-ignored)
│   ├── processed/       (git-ignored)
│   └── external/        (git-ignored)
│
├── results/            Default output of the main template (git-ignored)
│   ├── figures/ tables/ models/ predictions/ reports/
│
├── docs/                This documentation set
├── vignettes/           Longer-form workflow write-ups (.Rmd)
├── tests/
│   ├── testthat.R
│   └── testthat/test-*.R     One file per R/ module
│
└── .github/
    ├── workflows/       R-CMD-check.yml, lint.yml
    ├── ISSUE_TEMPLATE/
    ├── pull_request_template.md
    └── dependabot.yml
```

## Why two implementations of the same logic?

This is the one structural decision in this repository that isn't obvious
from the file tree, so it's worth explaining directly.

**`templates/analyse_donnees_template.R`** is the original deliverable: a
single file, ~2,900 lines, 26 numbered sections, meant to be copied into a
brand new project directory and edited in place. Its entire value
proposition is that it has **zero dependency on the rest of this
repository** — you can take that one file, drop it anywhere, and it works.
Splitting it into a package would break that property.

**`R/`** exists for a different audience: people who want to write their own
15-line driver script instead of editing a 2,900-line one, or who want to
`testthat`-cover individual pieces of logic, or who want to reuse just the
statistics functions in an unrelated project. The functions in `R/` are the
same logic as the template, refactored to take explicit arguments instead of
reading global constants (`SEED`, `PALETTE`, `ALPHA`, ...) — which also
happens to make them independently testable (see `tests/testthat/`).

## Why is `R/` not an installable package?

There is intentionally **no `DESCRIPTION`/`NAMESPACE`** at the repository
root. Turning `R/` into a real package would require it to pass `R CMD
check` (a much larger, ongoing maintenance commitment: `Depends`/`Imports`
declarations, `.Rd` files generated and kept current, namespace exports,
versioning), and the actual usage pattern here — `source("R/load_all.R")`
inside a short driver script — doesn't need that machinery. If this project
grows into something people `library()`-install from CRAN or GitHub, turning
`R/` into a real package (with `usethis::create_package()` and
`roxygen2::roxygenise()` to generate `NAMESPACE`/`man/` from the existing
roxygen comments, which are already in place) is a reasonable next step —
see the "Planned" note in [`docs/faq.md`](faq.md).

## Why are `examples/*/results/` committed, but the top-level `results/` isn't?

`results/` is where *your* analysis, on *your* data, gets written by
default — it's disposable, regenerable, and potentially sensitive, so it's
git-ignored (see [`.gitignore`](../.gitignore) and
[`data/README.md`](../data/README.md)). `examples/*/results/` are the
outputs of the three example scripts running on public/simulated data; they
are committed on purpose, so a reviewer can see what the pipeline actually
produces without needing to install R first.
