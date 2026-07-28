test_that("fit_kaplan_meier fits survival curves and a valid log-rank p-value", {
  set.seed(1)
  n <- 100
  df <- data.frame(
    time  = c(stats::rexp(n / 2, rate = 0.05), stats::rexp(n / 2, rate = 0.15)),
    event = stats::rbinom(n, 1, 0.8),
    group = factor(rep(c("A", "B"), each = n / 2))
  )

  res <- fit_kaplan_meier(df, "time", "event", "group")
  expect_s3_class(res$fit, "survfit")
  expect_s3_class(res$logrank, "survdiff")
  expect_true(is.numeric(res$p_logrank))
  expect_true(res$p_logrank >= 0 && res$p_logrank <= 1)

  # groups drawn from very different hazards -> log-rank should reject H0
  expect_lt(res$p_logrank, 0.05)
})

test_that("fit_kaplan_meier accepts a factor-coded event column", {
  set.seed(1)
  n <- 60
  df <- data.frame(
    time  = stats::rexp(n, 0.1),
    event = factor(stats::rbinom(n, 1, 0.7)),   # 0/1 as a factor, not numeric
    group = factor(rep(c("A", "B"), each = n / 2))
  )
  res <- fit_kaplan_meier(df, "time", "event", "group")
  expect_s3_class(res$fit, "survfit")
})

test_that("fit_cox_model recovers the correct hazard direction from a known simulation", {
  set.seed(1)
  n <- 300
  x <- stats::rnorm(n)
  # By construction, larger x -> larger hazard rate -> shorter survival time.
  rate <- exp(0.8 * x) * 0.05
  event_time <- stats::rexp(n, rate = rate)
  censor_time <- stats::runif(n, 0, 30)
  df <- data.frame(
    time  = pmin(event_time, censor_time),
    event = as.integer(event_time <= censor_time),
    x     = x
  )

  res <- fit_cox_model(df, "time", "event", covariates = "x")
  expect_s3_class(res$model, "coxph")
  # Coefficient for x must be positive: higher x increases the hazard.
  expect_gt(unname(stats::coef(res$model)["x"]), 0)

  if (!is.null(res$hazard_ratios)) {
    hr_x <- res$hazard_ratios$hazard_ratio[res$hazard_ratios$term == "x"]
    expect_gt(hr_x, 1)   # exponentiated coefficient > 1 confirms "risk factor" direction
  }
})

test_that("fit_cox_model accepts a factor-coded event column", {
  set.seed(1)
  n <- 80
  df <- data.frame(
    time  = stats::rexp(n, 0.08),
    event = factor(stats::rbinom(n, 1, 0.6)),
    x     = stats::rnorm(n)
  )
  res <- fit_cox_model(df, "time", "event", covariates = "x")
  expect_s3_class(res$model, "coxph")
})

test_that("check_proportional_hazards runs on a fitted Cox model and returns a cox.zph object", {
  set.seed(1)
  n <- 150
  x <- stats::rnorm(n)
  df <- data.frame(
    time  = stats::rexp(n, rate = exp(0.5 * x) * 0.05),
    event = 1L,
    x     = x
  )
  res <- fit_cox_model(df, "time", "event", covariates = "x")
  zph <- check_proportional_hazards(res$model)
  expect_s3_class(zph, "cox.zph")
  expect_true("x" %in% rownames(zph$table))
})
