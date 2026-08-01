test_that("generate_report writes a readable text report with the expected sections", {
  df <- simulate_dataset(n = 30, seed = 1)
  out <- tempfile(fileext = ".txt")
  generate_report(out, project_name = "Test project", project_author = "A. Test",
                  data_type = "medical", data_source = "demo", seed = 1,
                  data_raw = df, data_final = df,
                  tests_results = data.frame(significatif = c("Oui", "Non", "Oui")),
                  metrics = data.frame(metrique = "AUC", valeur = 0.9))
  expect_true(file.exists(out))
  content <- paste(readLines(out, warn = FALSE), collapse = "\n")
  expect_match(content, "Test project")
  expect_match(content, "DATASET")
  expect_match(content, "STATISTICAL TESTS")
  expect_match(content, "MODEL PERFORMANCE")
  expect_match(content, "LIMITATIONS")
  expect_match(content, "SESSION INFORMATION")
  unlink(out)
})

test_that("generate_report_pdf produces a valid, non-trivial PDF file", {
  df <- simulate_dataset(n = 30, seed = 1)
  df <- convert_types(df, factors = c("sex", "target"))
  p <- plot_categorical(df, "sex")

  out <- tempfile(fileext = ".pdf")
  generate_report_pdf(out, project_name = "Test project", data_raw = df, data_final = df,
                      tests_results = data.frame(significatif = c("Oui", "Non")),
                      metrics = data.frame(metrique = "AUC", valeur = 0.9),
                      figures = list("Sex distribution" = p))

  expect_true(file.exists(out))
  expect_gt(file.info(out)$size, 1000)

  con <- file(out, "rb")
  on.exit(close(con))
  magic <- readBin(con, "raw", 4)
  expect_equal(rawToChar(magic), "%PDF")
  unlink(out)
})

test_that("generate_report_pdf tolerates a NULL/broken figure instead of aborting the report", {
  df <- simulate_dataset(n = 20, seed = 1)
  out <- tempfile(fileext = ".pdf")
  expect_no_error(
    generate_report_pdf(out, project_name = "Test", data_raw = df, data_final = df,
                        figures = list("Missing" = NULL, "Bad" = "not a ggplot object"))
  )
  expect_true(file.exists(out))
  unlink(out)
})

test_that("generate_report and generate_report_pdf agree on the underlying content", {
  # Both formats are built from the same .build_report_sections() so they
  # cannot silently drift apart the way templates/ and R/ once did.
  df <- simulate_dataset(n = 20, seed = 1)
  sections <- .build_report_sections("Test", NULL, NULL, NULL, NULL, df, df, NULL, NULL)
  expect_true(all(c("header", "dataset", "tests", "metrics", "limitations") %in% names(sections)))
  expect_match(sections$header[2], "Test")
  expect_match(sections$dataset[2], "Raw data")
})
