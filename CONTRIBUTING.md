# Contributing

Thanks for considering a contribution. This project welcomes bug reports,
documentation fixes, new examples, and new functions in `R/`.

## Workflow

1. **Fork and clone** the repository.
   ```bash
   git clone https://github.com/<you>/r-data-template.git
   cd r-data-template
   ```
2. **Restore the environment.**
   ```r
   install.packages("renv")
   renv::restore()
   ```
3. **Create a branch** for your change.
   ```bash
   git checkout -b fix/short-description
   ```
4. **Make your change.**
   * Changes to `templates/analyse_donnees_template.R`: keep it
     self-contained — it must not `source()` anything from `R/`.
   * Changes to `R/`: add or update a roxygen2 comment block above every
     function you touch (see any existing file in `R/` for the format).
   * New functionality generally belongs in both places if it's core
     pipeline logic, or just in `R/` if it's a composable addition — see
     [`docs/project_structure.md`](docs/project_structure.md) for the
     reasoning behind the split.
5. **Run the tests.**
   ```bash
   Rscript tests/testthat.R
   ```
   All tests must pass. Add a test in `tests/testthat/test-<module>.R` for
   any new function.
6. **Update the docs.** If you changed behaviour described in `docs/*.md` or
   the README, update it in the same PR — this repository treats
   documentation drift as a bug.
7. **Lint.** The CI `lint` workflow runs this on every push/PR and fails the
   build on any warning, so run it locally before opening a PR.
   ```r
   lintr::lint_dir("R")
   ```
   Project-specific rules and disabled linters (with rationale) are in
   [`.lintr`](.lintr).
8. **Commit and push.**
   ```bash
   git add <files>
   git commit -m "Short, imperative description of the change"
   git push origin fix/short-description
   ```
9. **Open a Pull Request** using the provided template
   ([`.github/pull_request_template.md`](.github/pull_request_template.md)).

## What makes a good contribution here

* **No fabricated functionality.** If a docs page describes something, the
  code must actually do it — mark anything unfinished as `Planned` /
  `Not yet implemented` rather than describing it as working.
* **No invented data.** Examples and tests use only public, simulated or
  synthetic data — never real patient/participant data (see
  [`data/README.md`](data/README.md) and [`SECURITY.md`](SECURITY.md)).
* **Statistical correctness over cleverness.** If you change a statistical
  method (a test, a correction, a default threshold), explain *why* in the
  PR description and update the relevant `docs/*.md` page.
* **Small, focused PRs** are easier to review than large ones that mix a
  bug fix with a refactor.

## Reporting a bug or requesting a feature

Use the issue templates: **Bug report**, **Feature request**, or
**Documentation** ([`.github/ISSUE_TEMPLATE/`](.github/ISSUE_TEMPLATE/)).

## Code of Conduct

By participating, you agree to abide by the
[Code of Conduct](CODE_OF_CONDUCT.md).

## Security issues

Do not open a public issue for a security vulnerability — see
[SECURITY.md](SECURITY.md) for how to report one responsibly.
