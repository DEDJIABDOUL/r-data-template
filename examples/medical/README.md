# Example: Medical / Clinical Workflow

A complete clinical-data analysis pipeline built on the reusable functions in
[`R/`](../../R/), from raw import to a validated classification model.

```
Clinical data → Cleaning → EDA → Statistics → Logistic regression → ROC/AUC
```

## Data

The **UCI Heart Disease (Cleveland)** dataset: 303 patients, 14 variables,
publicly available from the [UCI Machine Learning
Repository](https://archive.ics.uci.edu/dataset/45/heart+disease). It is
downloaded on the fly by `import_demo()`. If no network connection is
available, the script automatically falls back to a simulated dataset with
the same structure (`simulate_dataset()`), so the example always runs.

No personally identifiable information is present in this dataset (it has
been anonymised and public for decades).

## What the script does

1. **Import** — `import_demo()`.
2. **Quality control** — `quality_control()`, with physiological plausibility
   bounds on age, resting blood pressure and cholesterol.
3. **Cleaning** — `clean_dataset()` + explicit typing of categorical codes
   (`sex`, `cp`, `target`, ...) and human-readable recoding (`recode_safe()`).
4. **EDA** — distribution plots (`plot_numeric()`) and group comparisons
   (`plot_group_compare()`).
5. **Statistics** — `run_statistical_tests()` across every predictor vs. the
   `target` outcome, with Benjamini-Hochberg FDR correction.
6. **Logistic regression (inference)** — `fit_logistic_model()` +
   `odds_ratio_table()` + a forest plot of adjusted odds ratios.
7. **Machine learning (prediction)** — `train_ml_model()` (stratified
   train/test split, 5-fold cross-validation, `positive_class = "Yes"` set
   explicitly — see [`docs/machine_learning.md`](../../docs/machine_learning.md)
   for why this must never be left to its alphabetical default) then
   `evaluate_classification()` for accuracy, sensitivity, specificity, F1 and
   AUC, with an ROC curve and confusion matrix.
8. **Report** — `generate_report()` writes a plain-text summary;
   `generate_report_pdf()` writes the same content as a PDF with the key
   figures (age by outcome, adjusted odds ratios, ROC curve, confusion
   matrix, calibration plot) embedded.

Every function used above is documented with a runnable example in
[`documentation/index.html`](../../documentation/index.html#exemple-medical),
which mirrors this exact script end-to-end with its real generated figures.

## Run it

```bash
# From the repository root
Rscript examples/medical/analysis.R
```

Outputs are written to `examples/medical/results/{figures,tables,reports}/`.

## Caveats

This example is for illustration and learning purposes only. It is **not** a
diagnostic tool. See [`docs/medical_data.md`](../../docs/medical_data.md) for
the full discussion of statistical and clinical limitations (validation,
overfitting, generalisability).
