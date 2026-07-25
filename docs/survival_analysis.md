# Survival Analysis

[`R/survival_analysis.R`](../R/survival_analysis.R) (template section 21).
Activates automatically when both `TIME_VARIABLE` and `EVENT_VARIABLE` are
set (`RUN_SURVIVAL <- TRUE`). Requires the `survival` package (`survminer`
for the plots — optional, falls back to base `plot()`).

## Key concepts

* **Right censoring**: a subject who has not experienced the event by the
  end of follow-up (lost to follow-up, or the study ended) contributes
  partial information rather than being discarded — this is the entire
  point of survival analysis instead of a simple time-to-event mean.
* **Hazard ratio (HR)**: ratio of instantaneous risks. HR > 1 = increased
  risk, HR < 1 = protective effect.
* **Proportional-hazards assumption**: the HR is assumed constant over
  time. **Always verify** with `check_proportional_hazards()` /
  `survival::cox.zph()` — do not report a Cox model without checking this.

## Usage

```r
km <- fit_kaplan_meier(data_final, time_var = "time", event_var = "event",
                       group_var = "treatment_arm")
km$fit         # survival::survfit object
km$p_logrank   # log-rank test p-value (H0: survival curves are identical)

plot_kaplan_meier(km$fit, data_final, group_var = "treatment_arm")
```

```r
cox <- fit_cox_model(data_final, time_var = "time", event_var = "event",
                     covariates = c("age", "sex", "treatment_arm"))
cox$model            # survival::coxph object
cox$hazard_ratios     # tidy table with 95% CI (requires broom)

zph <- check_proportional_hazards(cox$model)
print(zph)
if (any(zph$table[, "p"] < 0.05)) {
  warning("Proportional-hazards assumption violated for at least one covariate")
}
```

## When the assumption is violated

Consider, in order of increasing complexity:

1. Stratify on the offending covariate (`strata(covariate)` in the Cox
   formula) instead of including it as a linear term.
2. Add a time-dependent covariate (`survival::tt()`).
3. Use a competing-risks model if patients can experience mutually
   exclusive event types (`survival::finegray()` or the `cmprsk` package —
   **not implemented in this repository**).

## Covariate count rule of thumb

Keep roughly 10 observed events per covariate in the Cox model to avoid
overfitting — with few events, prefer a smaller, pre-specified covariate
set over an exploratory one. `examples/` does not currently include a
survival-analysis worked example (the bundled UCI Heart Disease dataset has
no time-to-event variable); adapt `examples/medical/analysis.R` by pointing
`TIME_VARIABLE`/`EVENT_VARIABLE` at your own data and calling the functions
above.
