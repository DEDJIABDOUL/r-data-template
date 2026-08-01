# Visualization

Every plot in this repository is built with `ggplot2`, follows the same
theme (`theme_projet()`, [`R/config.R`](../R/config.R)) and the same
colour-blind-safe 8-colour palette (`default_palette()`, an Okabe-Ito-style
set: `#0072B2 #D55E00 #009E73 #CC79A7 #E69F00 #56B4E9 #F0E442 #999999`).

## Layer-by-layer convention

```r
ggplot(data, aes(...))       # data + aesthetic mappings
  + geom_*()                  # geometric representation
  + stat_*() / geom_smooth()  # statistical layer (trend, confidence interval)
  + scale_*()                 # scales (colours, axes)
  + facet_*()                 # small multiples
  + labs() + theme()          # labelling and styling
```

## Building blocks used across the codebase

| Function | Purpose | Module |
|---|---|---|
| `plot_numeric()`, `plot_categorical()` | Single-variable EDA | [`R/eda.R`](../R/eda.R) |
| `plot_scatter()`, `plot_group_compare()`, `plot_cat_cat()` | Two-variable EDA | [`R/eda.R`](../R/eda.R) |
| `plot_correlation_heatmap()`, `flag_multicollinearity()`, `plot_bar_error()` | Correlation / group summaries | [`R/visualization.R`](../R/visualization.R) |
| `plot_bland_altman()` | Agreement between two measurement methods | [`R/visualization.R`](../R/visualization.R) |
| `plot_waterfall()`, `plot_swimmer()` | Oncology: tumour response magnitude / timing | [`R/visualization.R`](../R/visualization.R) |
| `plot_forest_or()` | Odds-ratio forest plot | [`R/multivariate.R`](../R/multivariate.R) |
| `plot_pca_scree()`, `plot_pca_individuals()`, `plot_pca_variables()`, `plot_kmeans_elbow()` | Dimensionality reduction | [`R/dimensionality_reduction.R`](../R/dimensionality_reduction.R) |
| `plot_roc_curve()`, `plot_confusion_matrix()`, `plot_calibration()`, `plot_regression_performance()` | Model evaluation | [`R/model_evaluation.R`](../R/model_evaluation.R) |
| `plot_volcano()`, `plot_ma()`, `plot_pvalue_histogram()`, `plot_heatmap_de()` | Differential expression | [`R/genomic_analysis.R`](../R/genomic_analysis.R) |

## Method comparison and oncology-trial plots

```r
plot_bland_altman(df, "method_A", "method_B")   # agreement, not correlation - see below

plot_waterfall(df, id_var = "patient_id", response_var = "best_response_pct")
plot_swimmer(df, id_var = "patient_id", duration_var = "months_on_treatment",
            start_var = "months_since_enrolment", event_var = "outcome")
```

`plot_bland_altman()` answers a different question than a scatter plot/
correlation coefficient: two methods can correlate at r > 0.99 while
disagreeing badly in absolute terms (a constant or proportional bias). It
plots the difference between two methods against their mean, with the bias
and 95% limits of agreement (`bias +/- 1.96 SD`) as reference lines — the
gold-standard approach for validating that a new measurement method agrees
with a reference one.

`plot_waterfall()`/`plot_swimmer()` are the two figures a reader expects in
an oncology trial report: the waterfall plot shows each patient's best
tumour response magnitude (RECIST-style thresholds by default: response
<= -30%, progression >= +20%), the swimmer plot adds the timing/duration
dimension the waterfall plot cannot show.

## Combining plots

`patchwork` combines multiple ggplots with `+` (side by side), `/` (stacked)
and shared legends via `plot_layout(guides = "collect")`:

```r
library(patchwork)
(p1 + p2) / (p3 + p4) +
  plot_annotation(title = "Summary", tag_levels = "A") &
  theme(legend.position = "bottom")
```

See template section 13 for a full worked example (scatter with reference
lines, facets, error bars, a boxplot with an annotated p-value, all combined
into one tagged 2x2 panel).

## Saving figures

```r
dirs <- create_project_dirs("results")
save_plot(p, "01_my_figure", dirs)                       # results/figures/01_my_figure.png, 300dpi
export_figure_publication(p, "Figure_1", dirs)            # PNG + PDF + TIFF, 600dpi, 170x120mm
```

Journal-submission conventions this template follows by default: >= 300 dpi
(600 dpi for the multi-format export), vector formats available (PDF),
standard column widths (85mm single / 170mm double column), and a palette
that remains distinguishable for colour-blind readers.
