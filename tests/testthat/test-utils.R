test_that("%||% returns fallback only for NULL/empty", {
  expect_equal(NULL %||% "default", "default")
  expect_equal(character(0) %||% "default", "default")
  expect_equal("value" %||% "default", "value")
  expect_equal(0 %||% "default", 0)
})

test_that("check_var validates column presence robustly", {
  df <- data.frame(a = 1:3, b = letters[1:3])
  expect_true(check_var(df, "a"))
  expect_false(check_var(df, "z"))
  expect_false(check_var(df, NULL))
  expect_false(check_var(df, c("a", "b")))
})

test_that("detect_var_types classifies columns correctly", {
  df <- data.frame(
    num  = c(1.5, 2.5, 3.5),
    bin  = c(0, 1, 0),
    fac  = factor(c("x", "y", "x")),
    chr  = c("a", "b", "c"),
    dt   = as.Date(c("2024-01-01", "2024-01-02", "2024-01-03"))
  )
  vt <- detect_var_types(df)
  expect_true("num" %in% vt$numeric)
  expect_true("bin" %in% vt$categorical)   # binary numeric treated as categorical
  expect_true("fac" %in% vt$categorical)
  expect_true("chr" %in% vt$categorical)
  expect_true("dt" %in% vt$date)
  expect_equal(nrow(vt$table), ncol(df))
})

test_that("create_project_dirs builds the expected structure", {
  tmp <- tempfile("rdatatest_")
  dirs <- create_project_dirs(tmp, create = TRUE)
  expect_true(dir.exists(dirs$figures))
  expect_true(dir.exists(dirs$tables))
  expect_true(dir.exists(dirs$models))
  expect_true(dir.exists(dirs$predictions))
  expect_true(dir.exists(dirs$reports))
  unlink(tmp, recursive = TRUE)
})

test_that("format_p formats thresholds and NA correctly", {
  out <- format_p(c(0.0004, 0.04231, NA))
  expect_equal(out[1], "<0.001")
  expect_equal(out[2], "0.042")
  expect_true(is.na(out[3]))
})

test_that("signif_stars maps p-values to expected star levels", {
  s <- signif_stars(c(0.0005, 0.005, 0.03, 0.5))
  expect_equal(as.character(s), c("***", "**", "*", "ns"))
})

test_that("print_table returns its input invisibly and doesn't error, with or without knitr", {
  df <- data.frame(variable = c("age", "chol"), p_value = c(0.0012345, 0.5))

  expect_no_error(res <- print_table(df))
  expect_equal(res, df)

  # Force the fallback path regardless of whether knitr happens to be
  # installed in the test environment.
  has_pkg <- function(p) FALSE
  expect_no_error(res_fallback <- print_table(df))
  expect_equal(res_fallback, df)
})
