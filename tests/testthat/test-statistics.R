test_that("describe_numeric returns correct summary statistics", {
  df <- data.frame(x = c(1, 2, 3, 4, 5))
  d <- describe_numeric(df, vars = "x")
  expect_equal(d$n, 5)
  expect_equal(d$moyenne, 3)
  expect_equal(d$mediane, 3)
  expect_equal(d$min, 1)
  expect_equal(d$max, 5)
})

test_that("describe_numeric splits by group when 'by' is provided", {
  df <- data.frame(x = c(1, 2, 10, 11), g = c("a", "a", "b", "b"))
  d <- describe_numeric(df, vars = "x", by = "g")
  expect_equal(sort(d$groupe), c("a", "b"))
  expect_equal(d$moyenne[d$groupe == "a"], 1.5)
  expect_equal(d$moyenne[d$groupe == "b"], 10.5)
})

test_that("describe_categorical reports counts and percentages that sum to 100", {
  df <- data.frame(cat = factor(c("x", "x", "y", "y", "y")))
  d <- describe_categorical(df, vars = "cat")
  expect_equal(sum(d$pourcentage), 100)
  expect_equal(d$effectif[d$modalite == "y"], 3)
})

test_that("test_numeric_by_group runs without error for 2 and 3+ groups, with and without pairing", {
  set.seed(1)
  df2 <- data.frame(x = c(rnorm(30, 0), rnorm(30, 2)), g = rep(c("A", "B"), each = 30))
  r2 <- test_numeric_by_group(df2, "x", "g")
  expect_s3_class(r2, "data.frame")
  expect_equal(r2$k_groupes, 2)
  expect_true(r2$p_value < 0.05)   # groups are clearly different by construction

  r2p <- test_numeric_by_group(df2, "x", "g", paired = TRUE)
  expect_s3_class(r2p, "data.frame")   # must not error (regression test for the
                                       # t.test.formula()/paired incompatibility)

  df3 <- data.frame(x = rnorm(60), g = rep(c("A", "B", "C"), each = 20))
  r3 <- test_numeric_by_group(df3, "x", "g")
  expect_equal(r3$k_groupes, 3)
  expect_true(r3$test %in% c("ANOVA", "Kruskal-Wallis"))
})

test_that("test_numeric_by_group returns NULL for a single-level group", {
  df <- data.frame(x = 1:10, g = rep("only", 10))
  expect_null(test_numeric_by_group(df, "x", "g"))
})

test_that("test_categorical_association selects Chi-squared or Fisher appropriately", {
  set.seed(1)
  df <- data.frame(a = sample(c("yes", "no"), 200, TRUE),
                   b = sample(c("x", "y"), 200, TRUE))
  r <- test_categorical_association(df, "a", "b")
  expect_s3_class(r, "data.frame")
  expect_true(r$test %in% c("Chi-squared", "Fisher's exact"))
})

test_that("run_statistical_tests applies multiple-testing correction and sorts by p-value", {
  set.seed(1)
  df <- data.frame(
    num1 = c(rnorm(50, 0), rnorm(50, 3)),
    num2 = rnorm(100),
    cat1 = factor(sample(c("x", "y"), 100, TRUE)),
    grp  = rep(c("A", "B"), each = 50)
  )
  res <- run_statistical_tests(df, c("num1", "num2"), c("cat1"), "grp")
  expect_true(all(c("p_ajustee", "significatif", "etoiles") %in% names(res)))
  expect_true(is.unsorted(res$p_value) == FALSE)
})
