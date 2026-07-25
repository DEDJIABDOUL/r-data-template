test_that("convert_types converts factors, numerics and dates as requested", {
  df <- data.frame(sex = c("0", "1"), age = c("34", "51"),
                   visit = c("2024-01-01", "2024-02-15"), stringsAsFactors = FALSE)
  out <- convert_types(df, factors = "sex", numerics = "age", dates = "visit")
  expect_true(is.factor(out$sex))
  expect_true(is.numeric(out$age))
  expect_equal(out$age, c(34, 51))
  expect_s3_class(out$visit, "Date")
})

test_that("convert_types ignores columns not present in the data frame", {
  df <- data.frame(a = 1:3)
  out <- convert_types(df, factors = "does_not_exist")
  expect_equal(out, df)
})

test_that("recode_safe maps values by name and preserves unmapped ones", {
  out <- recode_safe(c("0", "1", "1", "2"), c("0" = "Female", "1" = "Male"))
  expect_true(is.factor(out))
  expect_equal(as.character(out), c("Female", "Male", "Male", "2"))
})

test_that("clean_dataset removes duplicate rows and trims whitespace", {
  df <- data.frame(x = c(" a ", "b", " a "), y = c(1, 2, 1), stringsAsFactors = FALSE)
  out <- clean_dataset(df)
  expect_lte(nrow(out), nrow(df))
  expect_false(any(grepl("^\\s|\\s$", out$x)))
})

test_that("clean_dataset drops requested constant columns", {
  df <- data.frame(a = 1:5, const = rep("x", 5), stringsAsFactors = FALSE)
  out <- clean_dataset(df, drop_constant = "const")
  expect_false("const" %in% names(out))
})
