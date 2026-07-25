# Security Policy

## Reporting a vulnerability

If you discover a security vulnerability in this repository (e.g. a code
pattern that could lead to credential leakage, unsafe deserialization, or
SQL injection in the import helpers), please **do not** open a public issue.

Instead, report it privately:

* Via GitHub's private vulnerability reporting, if enabled on this
  repository (**Security** tab → **Report a vulnerability**), or
* By contacting the repository owner directly through their GitHub profile.

Please include:

* A description of the vulnerability and its potential impact.
* Steps to reproduce it (a minimal example is ideal).
* Your assessment of severity, if you have one.

We aim to acknowledge reports within a few days and to follow up with a fix
timeline once the issue is confirmed.

## Scope

This is a template repository for R-based data analysis. The main risk
surfaces are:

* **Credential handling** in [`R/import.R`](R/import.R)'s `import_sql()` —
  credentials must always be passed via environment variables
  (`Sys.getenv()`), never hard-coded. If you find a code path in this
  repository that hard-codes or logs a credential, that's a bug — report it.
* **Data exposure** — this repository must never contain real patient,
  participant, or otherwise personally identifying data. See
  [`data/README.md`](data/README.md).
* **Supply chain** — dependencies are pinned via `renv.lock`
  (see [`docs/reproducibility.md`](docs/reproducibility.md)) and
  `.github/dependabot.yml` monitors for known-vulnerable versions.

## Handling secrets

* Local credentials belong in a git-ignored `.Renviron` file — copy
  [`.Renviron.example`](.Renviron.example) and fill in real values there,
  never in a script.
* Never commit `.Renviron`, API keys, tokens, or connection strings with
  embedded passwords.
* If a secret is accidentally committed, treat it as compromised: rotate/
  revoke it immediately, then remove it from history (e.g. with
  `git filter-repo` or BFG Repo-Cleaner) — simply deleting the file in a new
  commit does **not** remove it from Git history.

## Data protection

Never upload real patient, participant, or otherwise personally identifying
data to this repository or to any third-party service (including AI
assistants, pastebins, or cloud storage) without explicit authorization and,
where applicable, the relevant ethics/IRB approval and data-processing
agreement. See the disclaimers in [`docs/medical_data.md`](docs/medical_data.md)
and [`docs/biological_data.md`](docs/biological_data.md).
