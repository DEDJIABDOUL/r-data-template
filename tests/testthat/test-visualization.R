test_that("EDA plotting functions return ggplot objects for valid inputs and NULL for invalid ones", {
  df <- simulate_dataset(n = 60, seed = 1)
  df <- convert_types(df, factors = c("sex", "target"))

  expect_s3_class(plot_numeric(df, "age"), "ggplot")
  expect_null(plot_numeric(df, "not_a_column"))

  expect_s3_class(plot_categorical(df, "sex"), "ggplot")
  expect_null(plot_categorical(df, "not_a_column"))

  expect_s3_class(plot_scatter(df, "age", "chol"), "ggplot")
  expect_null(plot_scatter(df, "age", "not_a_column"))

  expect_s3_class(plot_group_compare(df, "age", "target"), "ggplot")
  expect_s3_class(plot_cat_cat(df, "sex", "target"), "ggplot")
})

test_that("plot_correlation_heatmap and flag_multicollinearity work together", {
  set.seed(1)
  x <- rnorm(100)
  df <- data.frame(x = x, y = x * 2 + rnorm(100, sd = 0.01), z = rnorm(100))

  p <- plot_correlation_heatmap(df)
  expect_s3_class(p, "ggplot")

  flagged <- flag_multicollinearity(df, threshold = 0.9)
  expect_true(all(c("x", "y") %in% unlist(flagged[, c("var1", "var2")])))
})

test_that("plot_pca_individuals and plot_pca_scree run on a run_pca() result", {
  set.seed(1)
  mat <- as.data.frame(matrix(rnorm(200), ncol = 4))
  pca <- run_pca(mat)
  expect_s3_class(plot_pca_scree(pca$variance_table, n_predictors = 4), "ggplot")
  expect_s3_class(plot_pca_individuals(pca), "ggplot")
  expect_s3_class(plot_pca_variables(pca), "ggplot")
})

test_that("save_plot and save_table write files under the expected directories", {
  tmp <- tempfile("rdatatest_")
  dirs <- create_project_dirs(tmp)

  p <- plot_categorical(convert_types(simulate_dataset(30), factors = "sex"), "sex")
  path_fig <- save_plot(p, "test_fig", dirs)
  expect_true(file.exists(path_fig))

  path_tab <- save_table(data.frame(a = 1:3), "test_tab", dirs)
  expect_true(file.exists(path_tab))

  # save = FALSE must be a safe no-op
  expect_null(save_plot(p, "test_fig2", dirs, save = FALSE))
  unlink(tmp, recursive = TRUE)
})
