test_that("evaluate_regression computes standard metrics for well-behaved predictions", {
  predictions <- data.frame(observe = c(1, 2, 3, 4, 5), predit = c(1.1, 1.9, 3.2, 3.8, 5.1))
  res <- evaluate_regression(predictions)
  expect_equal(res$metrique, c("RMSE", "MAE", "R2", "MAPE (%)"))
  expect_true(all(is.finite(res$valeur)))
})

test_that("evaluate_regression excludes observe == 0 from MAPE instead of returning Inf", {
  # Regression test: MAPE divides by the observed value, so a single
  # observe == 0 (e.g. a delta/biomarker at baseline) used to silently turn
  # the whole metric into Inf, with no warning, contaminating the entire
  # metrics table.
  predictions <- data.frame(observe = c(0, 2, 4, 0, 5), predit = c(0.5, 2.1, 3.8, 0.2, 4.9))

  expect_warning(res <- evaluate_regression(predictions), "excluded from MAPE")
  mape <- res$valeur[res$metrique == "MAPE (%)"]
  expect_true(is.finite(mape))

  nonzero <- predictions[predictions$observe != 0, ]
  expected_mape <- round(mean(abs((nonzero$observe - nonzero$predit) / nonzero$observe)) * 100, 4)
  expect_equal(mape, expected_mape)

  # RMSE/MAE/R2 must still use every row, zero-observed included.
  obs <- predictions$observe
  pred <- predictions$predit
  expect_equal(res$valeur[res$metrique == "RMSE"], round(sqrt(mean((obs - pred)^2)), 4))
})

test_that("evaluate_regression returns MAPE = NA when every observed value is 0", {
  predictions <- data.frame(observe = c(0, 0, 0), predit = c(0.1, -0.2, 0.05))
  expect_warning(res <- evaluate_regression(predictions), "excluded from MAPE")
  expect_true(is.na(res$valeur[res$metrique == "MAPE (%)"]))
})

test_that("brier_score is 0 for perfect predictions and 0.25 for an uninformative one", {
  perfect <- data.frame(observe = factor(c("Malade", "Sain", "Malade", "Sain")),
                        probabilite = c(1, 0, 1, 0))
  expect_equal(brier_score(perfect, "Malade"), 0)

  coin_flip <- data.frame(observe = factor(c("Malade", "Sain", "Malade", "Sain")),
                          probabilite = c(0.5, 0.5, 0.5, 0.5))
  expect_equal(brier_score(coin_flip, "Malade"), 0.25)
})

test_that("plot_calibration returns a ggplot and its subtitle matches brier_score()", {
  set.seed(1)
  n <- 300
  x1 <- stats::rnorm(n)
  y <- factor(ifelse(stats::rbinom(n, 1, stats::plogis(1.2 * x1)) == 1, "Malade", "Sain"))
  prob_malade <- 1 - stats::predict(stats::glm(y ~ x1, family = stats::binomial), type = "response")
  predictions <- data.frame(observe = y, probabilite = prob_malade)

  p <- plot_calibration(predictions, "Malade")
  expect_s3_class(p, "ggplot")
  expect_match(p$labels$subtitle, as.character(round(brier_score(predictions, "Malade"), 4)),
              fixed = TRUE)
})

test_that("plot_calibration reduces the bin count with a message when probabilities are coarse", {
  # Regression-style edge case: cut() on duplicated quantile breaks errors
  # outright ("invalid number of intervals") on few distinct predicted
  # probabilities (small test set, or a model like a shallow tree with few
  # distinct outputs) unless breaks are de-duplicated first.
  predictions <- data.frame(observe = factor(rep(c("Malade", "Sain"), 50)),
                            probabilite = rep(c(0.2, 0.8), 50))
  expect_message(p <- plot_calibration(predictions, "Malade", n_bins = 20),
                "Only 2 distinct bin\\(s\\)")
  expect_s3_class(p, "ggplot")
})

test_that("plot_calibration errors clearly when every predicted probability is identical", {
  predictions <- data.frame(observe = factor(rep(c("Malade", "Sain"), 10)), probabilite = 0.5)
  expect_error(plot_calibration(predictions, "Malade"), "identical")
})

test_that("evaluate_classification's metrics table includes the Brier score", {
  skip_if_not_installed("caret")
  set.seed(1)
  n <- 200
  x1 <- stats::rnorm(n)
  statut <- factor(ifelse(stats::rbinom(n, 1, stats::plogis(1.2 * x1)) == 1, "Malade", "Sain"))
  df <- data.frame(statut = statut, x1 = x1)

  res <- train_ml_model(df, "statut", method = "logistic", positive_class = "Malade", seed = 1)
  ev <- evaluate_classification(res$predictions, res$positive_class)
  expect_true("Brier score" %in% ev$metrics$metrique)
  expect_equal(ev$metrics$valeur[ev$metrics$metrique == "Brier score"],
              round(brier_score(res$predictions, res$positive_class), 4))
})
