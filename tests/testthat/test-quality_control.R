test_that("quality_control flags duplicated rows", {
  df <- data.frame(a = c(1, 1, 2), b = c("x", "x", "y"), stringsAsFactors = FALSE)
  qc <- quality_control(df)
  expect_equal(qc$doublons$valeur[qc$doublons$indicateur == "Duplicated rows"], 1)
})

test_that("quality_control flags constant and near-constant columns", {
  df <- data.frame(
    constant = rep(1, 20),
    near_constant = c(rep(1, 19), 2),
    varied = 1:20
  )
  qc <- quality_control(df, near_zero_var_threshold = 0.9)
  st <- setNames(qc$constantes$statut, qc$constantes$variable)
  expect_equal(st[["constant"]], "CONSTANTE")
  expect_equal(st[["near_constant"]], "QUASI CONSTANTE")
  expect_equal(st[["varied"]], "OK")
})

test_that("quality_control flags implausible values against provided bounds", {
  df <- data.frame(age = c(30, 45, 250, -5))
  qc <- quality_control(df, bounds = list(age = c(0, 120)))
  expect_equal(qc$valeurs_impossibles$n_hors_bornes[qc$valeurs_impossibles$variable == "age"], 2)
})

test_that("quality_control identifies rare factor levels", {
  df <- data.frame(grp = factor(c(rep("common", 99), "rare")))
  qc <- quality_control(df, rare_level_threshold = 0.05)
  expect_true("rare" %in% qc$modalites_rares$modalite)
})
