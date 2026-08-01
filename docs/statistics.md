# Statistics

## Descriptive statistics

```r
describe_numeric(data_final, vars = c("age", "chol"), by = "target")
describe_categorical(data_final, vars = c("sex", "cp"), by = "target")
```

`describe_numeric()` reports n, mean, SD, variance, min/Q1/median/Q3/max,
IQR, coefficient of variation and SEM. `describe_categorical()` reports
counts and percentages, columnwise when `by` is given (percentages sum to
100% within each group).

## Printing tables in the console

```r
print_table(run_statistical_tests(data_final, num_vars, cat_vars, "target"))
```

Base R's `print(x, row.names = FALSE)` is usable but numeric columns with
mixed decimal-digit counts (`0.001`, `1.6`, `12`) don't visually line up.
`print_table()` ([`R/utils.R`](../R/utils.R)) uses
`knitr::kable(format = "simple")` when `knitr` is installed — a plain-text
table layout meant for terminal/console output specifically (unlike
`kable()`'s *default* format, which is Markdown pipe syntax meant for a
rendered document) — with numeric columns aligned and rounded consistently.
Falls back to `print(x, row.names = FALSE)` when `knitr` isn't installed,
so every caller stays usable either way. Used throughout `examples/*/analysis.R`
for `run_statistical_tests()`, `describe_numeric()`, `detect_outliers()` and
model-evaluation metrics tables.

For a rendered document (HTML/PDF/Word) rather than console output, use
`knitr::kable()` directly inside an R Markdown/Quarto chunk instead — see
[`vignettes/introduction.Rmd`](../vignettes/introduction.Rmd) for a worked
example, and [`docs/reproducibility.md`](reproducibility.md) for
`generate_report_pdf()`, this project's non-knitr PDF report.

## Adaptive test selection

`run_statistical_tests()` ([`R/statistics.R`](../R/statistics.R)) applies
this decision tree to every variable against a grouping variable, and
returns one combined, corrected results table:

```
Numeric ~ 2 groups
  normal + equal variances     → Student's t-test
  normal + unequal variances   → Welch's t-test
  not normal                    → Mann-Whitney (Wilcoxon)
  paired = TRUE                 → paired variant of the above

Numeric ~ 3+ groups
  normal        → ANOVA (+ Tukey post-hoc, not automated — see below)
  not normal     → Kruskal-Wallis (+ Dunn post-hoc, not automated)

Categorical ~ categorical
  all expected counts >= 5     → Chi-squared test of independence
  any expected count < 5        → Fisher's exact test
```

Normality is checked per group with Shapiro-Wilk (`check_normality()`, valid
for 3–5000 observations); variance equality with Levene's test
(`car::leveneTest()`, falling back to Bartlett's test if `car` isn't
installed).

### When normality can't be tested at all

Two situations fall outside Shapiro-Wilk's `3–5000` range, and
`test_numeric_by_group()`/`run_statistical_tests()` handle each explicitly
rather than silently defaulting to non-parametric — every non-obvious
decision is surfaced in the result's **`note` column**:

* **A constant group** (zero variance — e.g. a biomarker below the
  detection limit for an entire arm, a dose fixed at 0 in a placebo arm).
  Normality is undefined here, not rejected; a non-parametric test is used
  as a precaution.
* **A group larger than 5000 observations** (biobank-scale data). By
  default (`large_n_parametric = TRUE`), normality is *assumed* via the
  Central Limit Theorem rather than falling back to non-parametric only
  because Shapiro-Wilk no longer applies at that sample size — pass
  `large_n_parametric = FALSE` to keep the conservative non-parametric
  default instead.

```r
res <- test_numeric_by_group(df, "biomarker", "arm")
res$note   # e.g. "Zero variance in group(s): placebo -> ..."
```

**Effect sizes are always reported alongside the p-value** — a p-value alone
says nothing about magnitude:

| Comparison | Effect size | Rough interpretation |
|---|---|---|
| 2 groups | Cohen's d | 0.2 small · 0.5 medium · 0.8 large |
| 3+ groups | eta-squared | 0.01 small · 0.06 medium · 0.14 large |
| categorical x categorical | Cramer's V | 0 = no association · 1 = perfect |

Both are computed directly with base R formulas — this template does not
depend on the `effectsize` package (see the note in
[`installation.md`](installation.md)).

Cramer's V is always computed from the *uncorrected* chi-squared statistic
(independent of whether the reported test is Chi-squared or Fisher's exact —
Yates' continuity correction is specific to the chi-squared p-value
approximation, not the effect-size formula). When expected counts are too
small for the Chi-squared test and Fisher's exact test is used instead, V is
still reported (there is no standardised small-sample analogue in base R)
but flagged via `note`, since an asymptotic approximation is least reliable
in exactly that regime.

### Multiple-testing correction

Running 20 tests at α = 0.05 produces about one false positive by chance
alone. `run_statistical_tests()` always applies `stats::p.adjust()`
(`P_ADJUST_METHOD`, default `"BH"` — Benjamini-Hochberg / false discovery
rate, the standard choice when running many tests, as is typical in biology
and omics). `"bonferroni"` is more conservative (controls the family-wise
error rate); `"holm"` is a less conservative step-down alternative.

### Post-hoc tests — not automated

**Not yet implemented.** When an ANOVA/Kruskal-Wallis is significant across
3+ groups, `run_statistical_tests()` tells you *that* something differs, not
*which* pair. Run manually, e.g.:

```r
TukeyHSD(aov(y ~ groupe, data = df))                                    # after ANOVA
rstatix::dunn_test(y ~ groupe, data = df, p.adjust.method = "BH")       # after Kruskal-Wallis
```

## Correlation

```r
cor_pvalues(df[num_vars], method = "spearman")     # pairwise p-value matrix
plot_correlation_heatmap(df[num_vars])              # matrix + significance stars
flag_multicollinearity(df[num_vars], threshold = 0.8)
```

Spearman (rank-based, robust to outliers and non-linear-but-monotonic
relationships) is the default; switch to `"pearson"` for linear
relationships between approximately normal variables. `|r| > 0.8` between
two predictors flags multicollinearity — check the VIF (below) before
including both in a regression model.

## Multivariable regression (inference, not prediction)

```r
fit <- fit_logistic_model(data_final, "target", predictors, select_aic = TRUE)
odds_ratio_table(fit$model_selected)
plot_forest_or(odds_ratio_table(fit$model_selected))
car::vif(fit$model_selected)   # multicollinearity: VIF > 5 (or 10) = problematic
```

This is deliberately a **separate concern from machine learning**
([`machine_learning.md`](machine_learning.md)): here the model is fit on all
the data to interpret and quantify associations (odds ratios / coefficients
+ confidence intervals); there, performance is measured on a held-out test
set. Conflating the two in a write-up is a common and serious mistake.

`select_aic = TRUE` runs bidirectional stepwise AIC selection
(`stats::step()`) on top of the full model — convenient, but it **biases
p-values and confidence intervals**. In clinical research, a model specified
a priori on biological/clinical grounds is generally preferred; treat
stepwise selection as exploratory, and say so explicitly if you report it.

## Assumptions this automation does not check for you

The decision tree above automates the standard case. It does not know
whether your observations are independent, whether you have repeated
measures on the same subjects (use `paired = TRUE`, or better, a mixed model
— `lme4::lmer()`), whether your design is stratified, or whether you have
censored data (see [`survival_analysis.md`](survival_analysis.md)).
Automation does not replace statistical reasoning about your specific study
design.
