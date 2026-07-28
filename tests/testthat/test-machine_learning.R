test_that("train_ml_model resolves positive_class explicitly, and warns on the implicit default", {
  set.seed(1)
  n <- 200
  x1 <- rnorm(n)
  p_malade <- plogis(1.2 * x1)
  statut <- ifelse(rbinom(n, 1, p_malade) == 1, "Malade", "Sain")
  df <- data.frame(statut = factor(statut), x1 = x1, x2 = rnorm(n))
  expect_equal(levels(df$statut), c("Malade", "Sain"))   # alphabetical: "Sain" sorts 2nd

  expect_message(
    res_default <- train_ml_model(df, "statut", method = "logistic", seed = 1),
    "positive_class not specified"
  )
  expect_equal(res_default$positive_class, "Sain")   # the un-clinical, alphabetical default

  res_explicit <- train_ml_model(df, "statut", method = "logistic",
                                 positive_class = "Malade", seed = 1)
  expect_equal(res_explicit$positive_class, "Malade")
})

test_that("train_ml_model errors clearly on an unknown positive_class", {
  df <- data.frame(statut = factor(c("Malade", "Sain", "Malade", "Sain")), x1 = rnorm(4))
  expect_error(train_ml_model(df, "statut", positive_class = "not_a_level"), "is not a level of")
})

test_that("evaluate_classification's AUC reflects positive_class, not the alphabetical level order", {
  set.seed(1)
  n <- 200
  x1 <- rnorm(n)
  p_malade <- plogis(1.2 * x1)
  statut <- ifelse(rbinom(n, 1, p_malade) == 1, "Malade", "Sain")
  df <- data.frame(statut = factor(statut), x1 = x1, x2 = rnorm(n))

  res <- train_ml_model(df, "statut", method = "logistic", positive_class = "Malade", seed = 1)
  ev <- evaluate_classification(res$predictions, res$positive_class)

  auc <- ev$metrics$valeur[ev$metrics$metrique == "AUC"]
  # A model trained on a genuine signal must score meaningfully above chance.
  # Before deriving `levels = c(negative, positive)` from `positive_class`,
  # this returned ~0.2 (i.e. inverted), because pROC::roc() defaulted to the
  # factor's alphabetical level order regardless of `positive_class`.
  expect_gt(auc, 0.6)
})
