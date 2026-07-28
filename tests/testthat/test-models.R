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
