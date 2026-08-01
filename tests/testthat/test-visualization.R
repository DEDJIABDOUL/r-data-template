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

test_that("plot_ridgeline/plot_lollipop/plot_dumbbell return ggplot objects, NULL if invalid", {
  df <- simulate_dataset(n = 60, seed = 1)
  df <- convert_types(df, factors = c("sex", "target"))

  expect_s3_class(plot_ridgeline(df, "chol", "target"), "ggplot")
  expect_null(plot_ridgeline(df, "not_a_column", "target"))

  genes <- data.frame(gene = paste0("g", 1:10), effet = stats::rnorm(10))
  expect_s3_class(plot_lollipop(genes, "gene", "effet"), "ggplot")
  expect_null(plot_lollipop(genes, "not_a_column", "effet"))

  paired <- data.frame(patient = paste0("p", 1:8),
                       avant = stats::rnorm(8, 10), apres = stats::rnorm(8, 12))
  expect_s3_class(plot_dumbbell(paired, "patient", "avant", "apres"), "ggplot")
  expect_null(plot_dumbbell(paired, "patient", "avant", "not_a_column"))
})

test_that("plot_bland_altman computes bias/limits of agreement and returns ggplot", {
  set.seed(1)
  n <- 50
  df <- data.frame(method_A = stats::rnorm(n, 100, 15))
  df$method_B <- df$method_A + 2   # method_B reads exactly 2 higher than method_A

  p <- plot_bland_altman(df, "method_A", "method_B")
  expect_s3_class(p, "ggplot")
  # bias = mean(method_A - method_B) = -2
  expect_match(p$labels$subtitle, "Bias = -2", fixed = TRUE)
  expect_null(plot_bland_altman(df, "method_A", "not_a_column"))
})

test_that("plot_waterfall categorises response/stable/progression using RECIST-style defaults", {
  df <- data.frame(patient = paste0("P", 1:6),
                   best_response_pct = c(-80, -30, -10, 0, 20, 60))
  p <- plot_waterfall(df, "patient", "best_response_pct")
  expect_s3_class(p, "ggplot")
  expect_equal(p$data$categorie, c("Response", "Response", "Stable", "Stable",
                                   "Progression", "Progression"))
  expect_null(plot_waterfall(df, "patient", "not_a_column"))
})

test_that("plot_swimmer handles the default (no start/event), and with start_var/event_var", {
  df <- data.frame(patient = paste0("P", 1:5), duration_months = c(2, 5, 8, 12, 20),
                   start_month = c(0, 1, 0, 3, 2),
                   event = c("Response", "Progression", "Ongoing", "Death", "Response"))

  p1 <- plot_swimmer(df, "patient", "duration_months")
  expect_s3_class(p1, "ggplot")

  p2 <- plot_swimmer(df, "patient", "duration_months", start_var = "start_month",
                     event_var = "event")
  expect_s3_class(p2, "ggplot")
  expect_null(plot_swimmer(df, "not_a_column", "duration_months"))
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
