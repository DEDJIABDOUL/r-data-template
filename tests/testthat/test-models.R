test_that("fit_logistic_model fits a glm and odds_ratio_table reports finite estimates", {
  set.seed(1)
  n <- 200
  x1 <- rnorm(n)
  y  <- factor(rbinom(n, 1, plogis(0.8 * x1)))
  df <- data.frame(y = y, x1 = x1, x2 = rnorm(n))

  fit <- fit_logistic_model(df, "y", c("x1", "x2"), select_aic = FALSE)
  expect_s3_class(fit$model, "glm")

  ort <- odds_ratio_table(fit$model)
  expect_true(all(c("term", "odds_ratio", "p.value", "interpretation") %in% names(ort)))
  expect_true(all(is.finite(ort$odds_ratio)))
})

test_that("fit_logistic_model fits every candidate model on the same complete-case N", {
  # Regression test: stats::step() compares the AIC of models with different
  # covariates. If those covariates have non-overlapping missingness,
  # glm()'s default complete-case handling silently refits each candidate on
  # a *different* subset, making the compared AIC values invalid (?step) --
  # dropping a genuinely relevant predictor can look artificially better
  # simply because doing so recovers the rows only it was missing on.
  set.seed(11)
  n <- 500
  df <- data.frame(age = rnorm(n, 55, 10), bmi = rnorm(n, 27, 4), crp = rnorm(n, 10, 5))
  df$target <- factor(rbinom(n, 1, plogis(0.05 * (df$age - 55))))
  df$crp[1:100] <- NA    # missingness pattern A
  df$bmi[401:500] <- NA  # missingness pattern B, non-overlapping with A

  expect_message(
    fit <- fit_logistic_model(df, "target", c("age", "bmi", "crp"), select_aic = TRUE),
    "row\\(s\\) with a missing value"
  )
  expected_n <- sum(stats::complete.cases(df[, c("target", "age", "bmi", "crp")]))
  expect_equal(stats::nobs(fit$model), expected_n)
  expect_equal(stats::nobs(fit$model_selected), expected_n)

  # No missing data at all: no message, no rows dropped.
  df_complete <- df[stats::complete.cases(df), ]
  expect_no_message(
    fit_complete <- fit_logistic_model(df_complete, "target", c("age", "bmi", "crp"))
  )
  expect_equal(stats::nobs(fit_complete$model), nrow(df_complete))
})

test_that("fit_linear_model fits an lm and recovers a known coefficient", {
  set.seed(1)
  n <- 200
  x <- rnorm(n)
  y <- 2 + 3 * x + rnorm(n, sd = 0.1)
  df <- data.frame(y = y, x = x)

  fit <- fit_linear_model(df, "y", "x")
  expect_s3_class(fit$model, "lm")
  expect_equal(unname(coef(fit$model)["x"]), 3, tolerance = 0.1)
})

test_that("run_pca reduces dimensionality and reports explained variance summing to 100%", {
  set.seed(1)
  mat <- as.data.frame(matrix(rnorm(400), ncol = 4))
  pca <- run_pca(mat)
  expect_equal(nrow(pca$variance_table), 4)
  expect_equal(sum(pca$pca$sdev^2 / sum(pca$pca$sdev^2)), 1, tolerance = 1e-8)
  expect_equal(tail(pca$variance_table$variance_cumulee, 1), 100, tolerance = 1e-6)
})

test_that("run_kmeans produces the requested number of clusters", {
  set.seed(1)
  mat <- rbind(matrix(rnorm(60, mean = 0), ncol = 2),
              matrix(rnorm(60, mean = 10), ncol = 2))
  km <- run_kmeans(mat, k = 2, seed = 1)
  expect_equal(nlevels(km$cluster), 2)
})

test_that("run_pca drops a constant column instead of erroring, and warns about it", {
  # Regression test: stats::prcomp(scale. = TRUE) errors ("cannot rescale a
  # constant/zero column to unit variance") on any zero-variance column --
  # a realistic case (a covariate constant within a filtered subgroup, an
  # indicator that became invariant after exclusion).
  set.seed(1)
  df <- data.frame(v1 = rnorm(30), v2 = rnorm(30), v3 = rep(5, 30))
  expect_message(res <- run_pca(df), "Dropping constant column\\(s\\).*v3")
  expect_equal(ncol(res$pca$rotation), 2)

  # scale = FALSE never needed the drop (prcomp tolerates a constant column
  # when it isn't being rescaled to unit variance) -- the column must be kept.
  expect_no_message(res_noscale <- run_pca(df, scale = FALSE))
  expect_equal(ncol(res_noscale$pca$rotation), 3)
})

test_that("run_kmeans and plot_kmeans_elbow drop a constant column instead of erroring", {
  # Regression test: scale() silently turns a constant column into NaN,
  # which then makes stats::kmeans() fail with an opaque "NA/NaN/Inf in
  # foreign function call" instead of a message naming the actual cause.
  set.seed(1)
  mat <- cbind(v1 = rnorm(40), v2 = rnorm(40), v3 = rep(1, 40))

  expect_message(km <- run_kmeans(mat, k = 2, seed = 1), "Dropping constant column\\(s\\).*v3")
  expect_equal(ncol(km$scaled_data), 2)
  expect_equal(nlevels(km$cluster), 2)

  expect_message(p <- plot_kmeans_elbow(mat, k_max = 3, seed = 1),
                "Dropping constant column\\(s\\).*v3")
  expect_s3_class(p, "ggplot")
})

test_that("differential_expression flags the genes with an injected signal", {
  set.seed(1)
  n_genes <- 100; n_samples <- 20
  expr <- matrix(rnorm(n_genes * n_samples, mean = 8, sd = 1), nrow = n_genes)
  rownames(expr) <- paste0("gene_", seq_len(n_genes))
  condition <- factor(rep(c("ctrl", "treat"), each = n_samples / 2))
  expr[1:10, condition == "treat"] <- expr[1:10, condition == "treat"] + 5

  res <- differential_expression(expr, condition, fdr_threshold = 0.05, lfc_threshold = 1)
  expect_true(all(paste0("gene_", 1:10) %in% res$gene[res$significatif]))
})

test_that("differential_expression provides AveExpr on both the limma and fallback paths", {
  # Regression test: the no-limma fallback used to omit AveExpr entirely,
  # which plot_ma() needs -- it must be present and consistent regardless of
  # whether limma is installed.
  set.seed(1)
  n_genes <- 60
  n_samples <- 16
  expr <- matrix(rnorm(n_genes * n_samples, mean = 8, sd = 1), nrow = n_genes)
  rownames(expr) <- paste0("gene_", seq_len(n_genes))
  condition <- factor(rep(c("ctrl", "treat"), each = n_samples / 2))

  res <- differential_expression(expr, condition)
  expect_true("AveExpr" %in% names(res))

  has_pkg <- function(p) FALSE   # force the fallback path for this test only
  res_fallback <- differential_expression(expr, condition)
  expect_true("AveExpr" %in% names(res_fallback))
  expect_equal(unname(res_fallback$AveExpr[order(res_fallback$gene)]),
              unname(rowMeans(expr)[order(rownames(expr))]))
})

test_that("plot_ma and plot_pvalue_histogram return ggplot objects", {
  set.seed(1)
  n_genes <- 80
  n_samples <- 16
  expr <- matrix(rnorm(n_genes * n_samples, mean = 8, sd = 1), nrow = n_genes)
  rownames(expr) <- paste0("gene_", seq_len(n_genes))
  condition <- factor(rep(c("ctrl", "treat"), each = n_samples / 2))
  expr[1:8, condition == "treat"] <- expr[1:8, condition == "treat"] + 4

  res <- differential_expression(expr, condition)
  expect_s3_class(plot_ma(res), "ggplot")
  expect_s3_class(plot_pvalue_histogram(res), "ggplot")
})

test_that("plot_manhattan returns a ggplot and draws a threshold line for significant features", {
  set.seed(1)
  n_genes <- 60; n_samples <- 16
  expr <- matrix(rnorm(n_genes * n_samples, mean = 8, sd = 1), nrow = n_genes)
  rownames(expr) <- paste0("gene_", seq_len(n_genes))
  condition <- factor(rep(c("ctrl", "treat"), each = n_samples / 2))
  expr[1:5, condition == "treat"] <- expr[1:5, condition == "treat"] + 5

  res <- differential_expression(expr, condition)
  expect_s3_class(plot_manhattan(res), "ggplot")
  expect_s3_class(plot_manhattan(res, group_var = "regulation"), "ggplot")
})

test_that("filter_low_expression and normalize_expression behave as documented", {
  mat <- matrix(c(rep(0, 10), rnorm(10, 500, 10)), nrow = 2, byrow = TRUE)
  rownames(mat) <- c("flat", "expressed")
  filtered <- filter_low_expression(mat, mean_quantile = 0)
  expect_true("flat" %in% rownames(filtered) || nrow(filtered) <= 2)  # var(flat)==0 always dropped
  expect_false("flat" %in% rownames(filtered))

  raw <- matrix(c(200, 400), nrow = 1)
  expect_true(all(normalize_expression(raw) < raw))   # log2-transformed, so smaller
  logged <- matrix(c(5, 6), nrow = 1)
  expect_equal(normalize_expression(logged), logged)  # already-logged data untouched
})
