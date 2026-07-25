test_that("summarise_missing reports correct counts and percentages", {
  df <- data.frame(a = c(1, NA, 3, NA), b = c(1, 2, 3, 4))
  s <- summarise_missing(df)
  expect_equal(s$n_manquants[s$variable == "a"], 2)
  expect_equal(s$pct_manquants[s$variable == "a"], 50)
  expect_equal(s$n_manquants[s$variable == "b"], 0)
})

test_that("impute_median_mode fills numeric NAs with the median and factor NAs with the mode", {
  df <- data.frame(
    num = c(1, 2, NA, 4),
    cat = factor(c("x", "x", NA, "y"))
  )
  out <- impute_median_mode(df)
  expect_false(anyNA(out$num))
  expect_equal(out$num[3], median(c(1, 2, 4)))
  expect_false(anyNA(out$cat))
  expect_equal(as.character(out$cat[3]), "x")
})

test_that("handle_missing dispatches to each strategy correctly", {
  df <- data.frame(a = c(1, NA, 3), b = c("x", "y", NA), stringsAsFactors = FALSE)

  expect_true(anyNA(handle_missing(df, "none")))
  expect_false(anyNA(handle_missing(df, "drop_rows")))
  expect_false(anyNA(handle_missing(df, "median_mode")$a))

  # drop_cols: with threshold 0, any column with >=1 NA is dropped
  out_cols <- handle_missing(df, "drop_cols", col_threshold = 0)
  expect_equal(ncol(out_cols), 0)

  expect_error(handle_missing(df, "not_a_strategy"), "Unknown missing-data strategy")
})
