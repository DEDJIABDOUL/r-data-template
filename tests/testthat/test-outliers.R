test_that("detect_outliers finds injected extreme values via the IQR rule", {
  set.seed(1)
  x <- c(rnorm(100, 50, 5), 500)   # one obvious outlier
  df <- data.frame(measurement = x)
  out <- detect_outliers(df, method = "iqr")
  expect_equal(out$n_outliers[out$variable == "measurement"], 1)
})

test_that("detect_outliers returns an empty data frame with no numeric columns", {
  df <- data.frame(a = letters[1:5])
  expect_equal(nrow(detect_outliers(df)), 0)
})

test_that("winsorize caps extreme values without changing length", {
  x <- c(1:98, 1000, -1000)
  w <- winsorize(x, p = 0.01)
  expect_equal(length(w), length(x))
  expect_lt(max(w), 1000)
  expect_gt(min(w), -1000)
  # Values well within the [1%, 99%] range are left untouched
  expect_equal(w[1:98], x[1:98])
})
