test_that("describe_numeric returns correct summary statistics", {
  df <- data.frame(x = c(1, 2, 3, 4, 5))
  d <- describe_numeric(df, vars = "x")
  expect_equal(d$n, 5)
  expect_equal(d$moyenne, 3)
  expect_equal(d$mediane, 3)
  expect_equal(d$min, 1)
  expect_equal(d$max, 5)
})

test_that("describe_numeric reports cv_pct as NA when the mean is not strictly positive", {
  # Regression test: cv_pct = sd/mean*100 used to be computed unconditionally,
  # producing nonsensical values (e.g. -374%) for any variable whose mean
  # crosses or sits at zero (deltas, log-ratios, change scores -- common in
  # biology), silently included in every descriptive ("Table 1") output.
  df <- data.frame(delta_tumeur = c(-3, -1, 0, 1, 2, -2))
  d <- describe_numeric(df)
  expect_true(is.na(d$cv_pct))

  df_pos <- data.frame(age = c(40, 50, 60, 70))
  d_pos <- describe_numeric(df_pos)
  expect_equal(d_pos$cv_pct, round(stats::sd(df_pos$age) / mean(df_pos$age) * 100, 1))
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

test_that("check_normality() returns NA instead of erroring on a constant vector", {
  # Regression test: stats::shapiro.test() errors ("all 'x' values are
  # identical") on a zero-variance vector, which used to propagate as an
  # uncaught error out of check_normality() and crash every caller.
  expect_true(is.na(check_normality(rep(0, 20))))
  expect_true(is.na(check_normality(rep(5, 4))))
})

test_that("test_numeric_by_group does not crash when one group has zero variance", {
  # Regression test: a biomarker below the detection limit for an entire
  # arm (a realistic clinical/biological pattern) used to crash this
  # function via an unguarded shapiro.test() inside check_normality().
  set.seed(1)
  df <- data.frame(
    group = factor(rep(c("A", "B"), each = 20)),
    biomarker = c(rep(0, 20), stats::rnorm(20, 5, 1))
  )
  res <- expect_no_error(test_numeric_by_group(df, "biomarker", "group"))
  expect_s3_class(res, "data.frame")
  expect_equal(res$test, "Mann-Whitney")
  expect_false(res$normalite)
  expect_match(res$note, "Zero variance in group\\(s\\): A")
})

test_that("run_statistical_tests does not abort the whole batch on one constant-group variable", {
  set.seed(1)
  n <- 40
  df <- data.frame(
    group = factor(rep(c("A", "B"), each = n / 2)),
    biomarker = c(rep(0, n / 2), stats::rnorm(n / 2, 5, 1)),
    other = stats::rnorm(n)
  )
  res <- expect_no_error(run_statistical_tests(df, c("biomarker", "other"), character(0), "group"))
  expect_equal(nrow(res), 2)
  expect_true("note" %in% names(res))
})

test_that("test_numeric_by_group assumes normality via CLT for large groups by default", {
  set.seed(1)
  big <- data.frame(group = factor(rep(c("A", "B"), each = 6000)), x = stats::rnorm(12000))

  res_default <- test_numeric_by_group(big, "x", "group")
  expect_true(res_default$normalite)
  expect_match(res_default$note, "Central Limit Theorem")

  res_strict <- test_numeric_by_group(big, "x", "group", large_n_parametric = FALSE)
  expect_false(res_strict$normalite)
  expect_equal(res_strict$test, "Mann-Whitney")
})

test_that("test_categorical_association selects Chi-squared or Fisher appropriately", {
  set.seed(1)
  df <- data.frame(a = sample(c("yes", "no"), 200, TRUE),
                   b = sample(c("x", "y"), 200, TRUE))
  r <- test_categorical_association(df, "a", "b")
  expect_s3_class(r, "data.frame")
  expect_true(r$test %in% c("Chi-squared", "Fisher's exact"))
  expect_true("note" %in% names(r))
})

test_that("test_categorical_association flags Cramer's V as approximate under Fisher's exact", {
  # Regression test: Cramer's V used to be silently derived from the same
  # chi-squared statistic regardless of whether Fisher's exact test was
  # used because expected counts were too small for the chi-squared
  # approximation -- exactly the regime where that approximation is least
  # trustworthy. It is still reported (no standardised small-sample
  # analogue exists in base R) but must now be flagged via `note`.
  tb <- matrix(c(1, 9, 0, 10), nrow = 2, dimnames = list(c("rare", "common"), c("x", "y")))
  df <- as.data.frame(as.table(tb))
  df <- df[rep(seq_len(nrow(df)), df$Freq), 1:2]
  names(df) <- c("a", "b")

  r <- test_categorical_association(df, "a", "b")
  expect_equal(r$test, "Fisher's exact")
  expect_true(is.finite(r$taille_effet))
  expect_match(r$note, "asymptotic approximation")

  # Chi-squared branch (large, balanced counts): no caveat expected.
  set.seed(1)
  df_ok <- data.frame(a = sample(c("yes", "no"), 400, TRUE),
                      b = sample(c("x", "y"), 400, TRUE))
  r_ok <- test_categorical_association(df_ok, "a", "b")
  expect_equal(r_ok$test, "Chi-squared")
  expect_true(is.na(r_ok$note))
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
