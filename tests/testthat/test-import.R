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

test_that("import_multi('bind_rows') stacks sources, fills missing columns and reports them", {
  tmp_a <- tempfile(fileext = ".csv"); writeLines(c("id,age,sex", "1,40,M", "2,55,F"), tmp_a)
  tmp_b <- tempfile(fileext = ".csv"); writeLines(c("id,age", "3,60", "4,45"), tmp_b)

  res <- import_multi(
    list(list(source = "csv", path = tmp_a, name = "centre_a"),
        list(source = "csv", path = tmp_b, name = "centre_b")),
    mode = "bind_rows")

  expect_equal(nrow(res$data), 4)
  expect_true("sex" %in% names(res$data))
  expect_true(all(is.na(res$data$sex[res$data$.source == "centre_b"])))

  sex_row <- res$report[res$report$colonne == "sex", ]
  expect_equal(sex_row$n_sources, 1)
  expect_equal(sex_row$sources_manquantes, "centre_b")

  unlink(c(tmp_a, tmp_b))
})

test_that("import_multi(mode = 'full_join') joins sources on a common key", {
  tmp_clin <- tempfile(fileext = ".csv")
  writeLines(c("patient_id,age", "1,40", "2,55"), tmp_clin)
  tmp_geno <- tempfile(fileext = ".csv")
  writeLines(c("patient_id,gene_x", "1,3.2", "3,1.1"), tmp_geno)

  res <- import_multi(
    list(list(source = "csv", path = tmp_clin, name = "clinical"),
        list(source = "csv", path = tmp_geno, name = "genomic")),
    mode = "full_join", by = "patient_id")

  expect_equal(nrow(res$data), 3)   # patients 1, 2, 3: full outer join
  expect_true(all(c("age", "gene_x") %in% names(res$data)))

  unlink(c(tmp_clin, tmp_geno))
})

test_that("import_multi requires 'by' for full_join and at least two sources", {
  tmp <- tempfile(fileext = ".csv"); writeLines(c("a", "1"), tmp)
  expect_error(
    import_multi(list(list(source = "csv", path = tmp)), mode = "bind_rows"),
    "at least two sources")
  expect_error(
    import_multi(
      list(list(source = "csv", path = tmp), list(source = "csv", path = tmp)),
      mode = "full_join"),
    "`by` is required")
  unlink(tmp)
})
