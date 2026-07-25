# Biological / Experimental Data

See [`examples/biological/`](../examples/biological/) for a complete,
runnable workflow on a simulated multi-group experiment.

## Recommended workflow

```
DATA_TYPE <- "biological"       # or "experimental"
GROUP_VARIABLE <- "condition"
```

1. Quality control + outlier detection per measurement
   (`detect_outliers()`) — remember that an extreme value in biology is
   often the most interesting data point, not an error (see
   [`data_preprocessing.md`](data_preprocessing.md)).
2. Group comparison: `plot_group_compare()` (violin + boxplot + jitter, with
   an automatic p-value) and `plot_bar_error()` (mean ± SEM — always state
   explicitly what the error bars represent).
3. Adaptive statistics: `run_statistical_tests()` picks ANOVA or
   Kruskal-Wallis per variable automatically ([`statistics.md`](statistics.md)).
4. Correlation structure (`plot_correlation_heatmap()`).
5. Unsupervised structure: PCA + k-means
   ([`R/dimensionality_reduction.R`](../R/dimensionality_reduction.R)) — a
   useful sanity check that your experimental groups actually separate in
   the measured variables, independent of the hypothesis-driven tests above.

## Repeated-measures / paired designs

If the same subjects are measured more than once (e.g. before/after a
treatment), set `paired = TRUE` in `test_numeric_by_group()` /
`run_statistical_tests()`, and prefer a mixed-effects model
(`lme4::lmer(y ~ condition + (1 | subject_id), data = df)`) over a plain
ANOVA, which assumes independent observations. This template does not fit
mixed models for you — `lme4` is a natural next dependency to add if your
design requires it.

## Batch effects

If samples were processed across multiple batches/plates/days, always check
a PCA coloured by batch alongside one coloured by condition before trusting
any comparison — see the genomics PCA example
([`genomic_data.md`](genomic_data.md)) for the same principle applied to
high-dimensional data; the same `run_pca()` + `plot_pca_individuals()`
functions work on any numeric matrix.

## Limitations to disclose

* Small sample sizes per group are common in bench biology; report exact n
  and consider whether normality tests (which have low power at small n)
  are even informative — when in doubt, non-parametric tests are the safer
  default.
* Multiple biomarkers measured on the same samples inflate the false
  discovery rate if untreated — `run_statistical_tests()` applies BH
  correction by default; do not report only the uncorrected p-value.
* Technical replicates are not biological replicates — pseudo-replication
  (treating technical replicates as independent observations) invalidates
  the statistical tests above; aggregate to one value per biological
  replicate before testing.
