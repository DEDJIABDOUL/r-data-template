# Example: Biological / Experimental Workflow

A group-comparison and unsupervised-structure workflow typical of bench
experiments (e.g. a 3-arm treatment study with several continuous
biomarkers), built on the reusable functions in [`R/`](../../R/).

```
Experimental data → QC → Group comparison → Statistics → PCA → Clustering
```

## Data

**Simulated.** `simulate_biological_data()` (defined at the top of
`analysis.R`) generates 75 samples (25 per group) across three experimental
conditions — `Control`, `Treatment_A`, `Treatment_B` — with 4 continuous
biomarkers:

| Biomarker     | Injected effect                          |
|---------------|-------------------------------------------|
| `biomarker_1` | Affected by both Treatment A and B         |
| `biomarker_2` | Mildly affected by Treatment A              |
| `biomarker_3` | No group effect (pure noise, for contrast) |
| `biomarker_4` | Affected by Treatment B only                |

A known signal is injected on purpose so the statistical tests and the
PCA/clustering below have something real to recover — `biomarker_3` is
included specifically to confirm the pipeline does **not** manufacture a
false positive out of noise.

## What the script does

1. **Simulate** the dataset (see above).
2. **Quality control** — `detect_outliers()` (Tukey/IQR rule) on each
   biomarker.
3. **Group comparison** — `plot_group_compare()` (violin + boxplot + jitter)
   and `plot_bar_error()` (mean ± SEM).
4. **Statistics** — `run_statistical_tests()` selects ANOVA or Kruskal-Wallis
   automatically per biomarker (based on normality), with FDR correction.
5. **Correlation** — `plot_correlation_heatmap()`.
6. **PCA and clustering** — `run_pca()`, `plot_pca_individuals()` (coloured
   by known condition) and `run_kmeans()` (unsupervised), so the
   unsupervised structure can be compared against the known experimental
   groups.
7. **Report** — `generate_report()` (plain text) and `generate_report_pdf()`
   (PDF with the correlation heatmap and PCA individuals plot embedded).

## Run it

```bash
# From the repository root
Rscript examples/biological/analysis.R
```

Outputs are written to `examples/biological/results/{figures,tables,reports}/`.

## Notes on repeated-measures designs

If your real experiment has repeated measurements on the same subjects
(e.g. before/after), set `paired = TRUE` in [`test_numeric_by_group()`](../../R/statistics.R)
and prefer a mixed model (`lme4::lmer()`) over a plain ANOVA — see
[`docs/statistics.md`](../../docs/statistics.md).
