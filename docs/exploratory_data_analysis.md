# Exploratory Data Analysis

[`R/eda.R`](../R/eda.R) auto-generates the plot appropriate to each variable
type or pair of types.

## Initial diagnostic

```r
diag <- explore_data(data_raw)
diag$meta     # dataset-level counts: rows, columns, duplicates, % missing...
diag$resume   # per-variable summary: type, n valid, n missing, mean, median, sd
diag$types    # detect_var_types() output, reused by every downstream function
```

## One variable

```r
plot_numeric(data_final, "age")        # histogram + density + boxplot + Q-Q plot
plot_categorical(data_final, "sex")    # bar chart with counts and percentages
```

## Two variables

```r
plot_scatter(data_final, "age", "chol")                    # + regression line & 95% CI
plot_scatter(data_final, "age", "chol", group = "target")   # one line per group
plot_group_compare(data_final, "chol", "target")            # violin + boxplot + jitter, auto p-value
plot_cat_cat(data_final, "sex", "target")                   # stacked/filled bar chart
```

`plot_group_compare()` annotates the subtitle with a Mann-Whitney (2 groups)
or Kruskal-Wallis (3+ groups) p-value automatically — see
[`statistics.md`](statistics.md) for the full test-selection logic used
elsewhere in the pipeline.

## Automated batch EDA (template section 11)

The main template loops `plot_numeric()`/`plot_categorical()` over every
detected numeric/categorical column (capped at `MAX_AUTO_PLOTS`, default 6,
to avoid saturating `results/figures/` on a wide dataset) and additionally
produces a `plot_group_compare()` panel for each numeric variable against
`GROUP_VARIABLE` when one is set.

## Correlation structure

See [`visualization.md`](visualization.md) for `plot_correlation_heatmap()`
and `flag_multicollinearity()`.
