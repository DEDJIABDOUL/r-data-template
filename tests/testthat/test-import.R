test_that("simulate_dataset produces a reproducible, well-formed dataset", {
  df1 <- simulate_dataset(n = 50, seed = 42)
  df2 <- simulate_dataset(n = 50, seed = 42)
  expect_equal(df1, df2)               # same seed -> identical output
  expect_equal(nrow(df1), 50)
  expect_true(all(c("age", "sex", "target") %in% names(df1)))
  expect_true(all(df1$target %in% c(0, 1)))
})

test_that("import_csv reads a delimited file and applies NA strings", {
  tmp <- tempfile(fileext = ".csv")
  writeLines(c("a,b", "1,x", "?,y", "3,z"), tmp)
  df <- import_csv(tmp, na = c("?"))
  expect_equal(nrow(df), 3)
  expect_true(is.na(df$a[2]))
  unlink(tmp)
})

test_that("import_csv errors clearly on a missing file", {
  expect_error(import_csv("does/not/exist.csv"), "not found")
})

test_that("import_rds round-trips a data frame", {
  tmp <- tempfile(fileext = ".rds")
  saveRDS(data.frame(x = 1:3), tmp)
  df <- import_rds(tmp)
  expect_equal(df$x, 1:3)
  unlink(tmp)
})

test_that("import_data dispatches to the correct source and rejects unknown ones", {
  df <- import_data("demo", seed = 1)   # forwarded to import_demo(seed=...)
  expect_s3_class(df, "data.frame")
  expect_gt(nrow(df), 0)
  expect_error(import_data("not_a_source"), "Unrecognised data source")
})
