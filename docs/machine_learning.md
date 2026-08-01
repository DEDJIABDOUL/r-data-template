# Machine Learning

[`R/machine_learning.R`](../R/machine_learning.R) wraps `caret` for
consistent train/test discipline across algorithms; evaluation lives in
[`R/model_evaluation.R`](../R/model_evaluation.R).

## Rules this pipeline enforces by construction

1. The **test set is used exactly once**, at the very end.
2. **Preprocessing is learned on train only.** `center`/`scale`/`nzv` are
   passed as `caret::train(preProcess = ...)`, i.e. computed inside each
   cross-validation fold — never on the full dataset before splitting.
   Doing otherwise is data leakage and inflates reported performance.
3. The split is **stratified** on the outcome
   (`caret::createDataPartition()` does this by default), preserving class
   prevalence in both sets.
4. Feature selection, if any, must happen **inside** cross-validation, never
   before it.

## Training

```r
ml <- train_ml_model(data_final, target_var = "target",
                     problem_type = "classification",   # or "regression"
                     method = "logistic",                # see table below
                     train_ratio = 0.80, cv_folds = 5, cv_repeats = 1,
                     class_threshold = 0.50,
                     positive_class = "Dead",             # ALWAYS set this explicitly
                     seed = 123)

ml$model          # caret::train object
ml$train_set, ml$test_set
ml$predictions    # observe / predit / probabilite (classification)
ml$positive_class
```

**Always pass `positive_class` explicitly for a classification target.** If
omitted, it defaults to the 2nd level of `target_var` in whatever order R
already assigned (typically alphabetical) — for a target coded
`"Alive"`/`"Dead"`, that silently picks `"Alive"` (it sorts first) as the
*negative* class and `"Dead"` as positive only by alphabetical accident.
Get the label wrong (e.g. a target coded `"Negative"`/`"Positive"`, where
alphabetical order happens to match clinical intent) and every downstream
metric — sensitivity, specificity, the ROC curve's direction — is silently
inverted, with no error raised. `train_ml_model()` prints a `message()`
naming the class it defaulted to whenever `positive_class` is left `NULL`,
precisely so this default is never silent.

| `method` | `caret` algorithm | Extra package |
|---|---|---|
| `logistic` | `glm` (binomial) | — |
| `linear` | `lm` | — |
| `random_forest` | `rf` | `randomForest` |
| `svm` | `svmRadial` | `kernlab` |
| `knn` | `knn` | — |
| `xgboost` | `xgbTree` | `xgboost` |

The three "extra package" backends are installed on demand (only when that
`method` is actually chosen — see `ensure_packages()` in
[`R/packages.R`](../R/packages.R)) rather than by every project, but their
exact versions **are** pinned in `renv.lock`, so choosing `random_forest`,
`svm` or `xgboost` after `renv::restore()` reproduces the same version
another analyst or CI run used, instead of silently pulling whatever is
current on CRAN that day.

`class_threshold` defaults to 0.5; lower it in a screening context to favour
sensitivity (fewer false negatives) at the cost of specificity.

## Evaluation

```r
ev <- evaluate_classification(ml$predictions, ml$positive_class)
ev$metrics             # Accuracy, Kappa, Sensitivity, Specificity, PPV, NPV, F1, Balanced Accuracy, AUC, Brier score
ev$confusion_matrix     # caret::confusionMatrix object
ev$roc                  # pROC::roc object (NULL if pROC isn't installed)

plot_roc_curve(ev$roc)
plot_confusion_matrix(ev$confusion_matrix)
plot_calibration(ml$predictions, ml$positive_class)  # see "Discrimination vs calibration" below

# Regression:
evaluate_regression(ml$predictions)                # RMSE, MAE, R2, MAPE
plot_regression_performance(ml$predictions)          # observed-vs-predicted + residuals
```

### Discrimination vs calibration

AUC/ROC measure **discrimination** only — whether a random positive scores
higher than a random negative. A model can have excellent discrimination
while being badly **miscalibrated** (e.g. a predicted 80% risk that only
30% of such patients actually experience): the ROC curve cannot show this
at all, which is exactly why the TRIPOD reporting guideline for clinical
prediction models requires calibration to be assessed separately.

```r
brier_score(ml$predictions, ml$positive_class)   # 0 = perfect, 0.25 = coin-flip on a balanced outcome
plot_calibration(ml$predictions, ml$positive_class, n_bins = 10)
```

`plot_calibration()` bins predictions by predicted probability and plots
the mean predicted probability against the observed event rate per bin —
points on the diagonal mean good calibration; points below it mean
over-confidence, above it mean under-confidence. `n_bins` is reduced
automatically (with a `message()`) when there aren't enough distinct
predicted probabilities to fill that many bins.

MAPE divides by the observed value, so it is undefined whenever `observe ==
0` (a delta or biomarker at baseline, common in biology). `evaluate_regression()`
excludes those rows from the MAPE calculation specifically (RMSE/MAE/R2 still
use every row) and raises a `warning()` naming how many were excluded; MAPE is
`NA` if every observed value is `0`.

### Reading the classification metrics

| Metric | Definition | Caveat |
|---|---|---|
| Accuracy | (TP+TN)/N | **Misleading with imbalanced classes** — a 95%-negative dataset gets 95% accuracy by always predicting negative |
| Sensitivity (recall) | TP/(TP+FN) | Ability to detect positives |
| Specificity | TN/(TN+FP) | Ability to rule out negatives |
| Precision (PPV) | TP/(TP+FP) | |
| F1 | Harmonic mean of precision and recall | |
| AUC | P(random positive scores higher than random negative) | 0.5 = chance · >0.8 good · >0.9 excellent |
| Kappa | Chance-corrected agreement | |

## Variable importance

```r
imp <- plot_variable_importance(ml$model)
imp$table   # data frame
imp$plot    # ggplot bar chart
```

## Comparing multiple algorithms

**Not automated as a single function** — the pattern (`caret::resamples()`
on models trained on the *same* cross-validation folds, for a statistically
valid comparison) is documented as a commented-out block in template section
18.8; adapt it directly:

```r
methods <- c("glm", "rf", "knn")
models <- lapply(methods, function(m) {
  set.seed(123)
  caret::train(target ~ ., data = train_set, method = m,
              trControl = ctrl, metric = "ROC", preProcess = c("center", "scale"))
})
names(models) <- methods
summary(caret::resamples(models))
```

## Limitations to state explicitly in any write-up

* Performance is estimated on a **single test split** — cross-validation
  during training measures stability across folds, but a truly independent,
  external validation cohort is the only way to confirm generalisability.
* `select_aic = TRUE` in the *inference* pipeline
  ([`statistics.md`](statistics.md)) is a different concern from model
  *selection* here — don't reuse one model's reported performance to
  interpret the other's coefficients.
