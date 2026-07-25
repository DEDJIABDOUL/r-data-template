# Medical / Clinical Data

See [`examples/medical/`](../examples/medical/) for a complete, runnable
workflow on the public UCI Heart Disease dataset.

## ⚠️ Not a diagnostic tool

This project is intended for research, educational and analytical purposes.
It is **not** a medical diagnostic tool and must not be used for clinical
decision-making without independent validation and regulatory approval
(e.g. as a Software as a Medical Device, where applicable).

## Recommended workflow

```
DATA_TYPE <- "medical"          # or "clinical"
PROBLEM_TYPE <- "classification"
TARGET_VARIABLE <- "outcome"
GROUP_VARIABLE  <- "outcome"
```

1. Quality control + cleaning ([`data_preprocessing.md`](data_preprocessing.md)),
   with physiologically plausible bounds set in `quality_control(bounds = ...)`
   (template section 06) — e.g. age 0–120, systolic BP 50–250.
2. Descriptive statistics by group — the "Table 1" every clinical paper
   needs (`describe_numeric()`/`describe_categorical()` with `by =`).
3. Statistical tests with multiple-testing correction
   ([`statistics.md`](statistics.md)).
4. Logistic regression for **inference**: adjusted odds ratios, forest plot,
   VIF, Hosmer-Lemeshow-style goodness of fit (`performance::performance_hosmer()`,
   if installed).
5. Machine learning for **prediction**: train/test split, cross-validation,
   confusion matrix, ROC/AUC ([`machine_learning.md`](machine_learning.md)).

## Points requiring judgment, not automation

* **Reference level of the outcome.** `stats::relevel(y, ref = "No")` (or
  equivalent) so odds ratios are interpretable in the expected direction —
  `recode_safe()` + `relevel()` as shown in `examples/medical/analysis.R`.
* **Decision threshold.** `CLASS_THRESHOLD` defaults to 0.5; in a screening
  context, lowering it trades specificity for sensitivity — the appropriate
  trade-off is a clinical decision, not a statistical default.
* **Plausibility bounds** for QC (`bounds` argument) must reflect your
  specific population and units (e.g. mg/dL vs mmol/L for cholesterol) —
  the defaults in the demo are calibrated to the UCI dataset, not to yours.

## Statistical and methodological limitations to disclose

* p-values come from automatically selected tests — verify the underlying
  assumptions actually match your study design (independence, repeated
  measures, stratification).
* Statistical association does not establish causation.
* Predictive performance is estimated on a single internal test split —
  external validation on an independent cohort is necessary before any
  claim of generalisability.
* Any data exclusion (outliers, incomplete records) must be documented and
  justified, not silently dropped.
* Selection bias: `handle_missing(strategy = "drop_rows")` is convenient but
  introduces bias whenever missingness isn't MCAR — see
  [`data_preprocessing.md`](data_preprocessing.md).

## Data protection

Never commit patient-identifying data to a public repository. See
[`data/README.md`](../data/README.md) and [`SECURITY.md`](../SECURITY.md).
Pseudonymisation, encryption at rest, and the appropriate ethics/IRB approval
are your responsibility as the analyst — this template does not implement or
verify any of them.
