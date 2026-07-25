# `data/`

This directory is a placeholder for your own data. **Nothing under
`data/raw/` or `data/processed/` is committed to this repository** (see
[`.gitignore`](../.gitignore)) — only this file and the `.gitkeep`
placeholders that keep the empty folders present in a fresh clone.

## Why raw data isn't versioned here

* **Size.** Git (and GitHub in particular) handles large binary/tabular
  files poorly; a dataset of any real size bloats the repository for every
  future clone.
* **Sensitivity.** Medical, clinical and biological datasets are frequently
  subject to consent, IRB/ethics-committee and data-protection constraints
  (GDPR, HIPAA, ...) that make public redistribution illegal or unethical,
  even accidentally, even if later deleted from history.
* **Licensing.** Public datasets (e.g. the UCI Heart Disease dataset used by
  `import_demo()`) usually have their own redistribution terms — link to the
  source rather than re-hosting a copy.

## Structure

| Folder | Contents | Regenerable? |
|---|---|---|
| `raw/` | Your original, unmodified data files. Treat as read-only. | No — this is the source of truth |
| `processed/` | Output of the cleaning/transformation pipeline (`data_clean`, `data_final`) | Yes — regenerate by re-running the pipeline |
| `external/` | Reference data from third parties (gene annotation, lookup tables, ...) that your analysis depends on but did not produce | Depends on the source |

## How to get the example datasets

* **Medical example** — no action needed. `import_demo()` downloads the
  public [UCI Heart Disease (Cleveland)
  dataset](https://archive.ics.uci.edu/dataset/45/heart+disease)
  automatically (303 patients, 14 variables, anonymised, public domain-style
  terms per the UCI ML Repository). If you are offline it falls back to a
  structurally identical simulated dataset.
* **Biological and genomic examples** — fully simulated in-script
  (`examples/biological/analysis.R`, `examples/genomic/analysis.R`); no
  download required.

## Using your own data

1. Drop your raw file(s) in `data/raw/` (they will **not** be committed).
2. Point the template at it: `DATA_SOURCE <- "csv"` (or `"excel"`/`"rds"`/`"sql"`)
   and `DATA_FILE <- "data/raw/your_file.csv"` — see
   [`docs/data_import.md`](../docs/data_import.md).
3. Never commit personally identifying data, even temporarily, even in a
   private branch that might later be merged — see
   [`SECURITY.md`](../SECURITY.md).

## Format expectations

Any tabular format the importers in [`R/import.R`](../R/import.R) support:
CSV/TSV, Excel (`.xlsx`/`.xls`), `.rds`, or a SQL query result. See
[`docs/data_import.md`](../docs/data_import.md) for the exact function
signatures and how to add a new format.
