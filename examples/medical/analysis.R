# ==============================================================================
# examples/medical/analysis.R
# ------------------------------------------------------------------------------
# Medical / clinical workflow example, built on the R/ modules.
#
#   Clinical data -> Cleaning -> EDA -> Statistics -> Logistic regression -> ROC/AUC
#
# Data: the UCI Heart Disease (Cleveland) dataset - 303 patients, public,
# anonymised. Downloaded on the fly by import_demo(); if no network
# connection is available it falls back to a simulated dataset with the same
# structure, so this script always runs end to end.
#
# Run from the repository root:
#   Rscript examples/medical/analysis.R
# ==============================================================================

find_repo_root <- function(start = getwd()) {
  d <- normalizePath(start, mustWork = TRUE)
  for (i in 1:6) {
    if (file.exists(file.path(d, "R", "load_all.R"))) return(d)
    parent <- dirname(d); if (parent == d) break; d <- parent
  }
  stop("Could not locate the repository root (R/load_all.R not found).")
}
root <- find_repo_root()
source(file.path(root, "R", "load_all.R"))

SEED <- 123
set.seed(SEED)
dirs <- create_project_dirs(file.path(root, "examples", "medical", "results"))

# ------------------------------------------------------------------------------
# 1. Import
# ------------------------------------------------------------------------------
section("1. Import (UCI Heart Disease, or simulated fallback)")
data_raw <- import_demo(seed = SEED)
cat("Raw data:", nrow(data_raw), "rows x", ncol(data_raw), "columns\n")

# ------------------------------------------------------------------------------
# 2. Quality control (on the untouched raw import)
# ------------------------------------------------------------------------------
section("2. Quality control")
qc <- quality_control(data_raw, bounds = list(age = c(0, 120), trestbps = c(50, 250),
                                              chol = c(50, 700), thalach = c(50, 250)))
print_table(subset(qc$constantes, statut != "OK"))
save_table(qc$manquants, "02_qc_missing", dirs)

# ------------------------------------------------------------------------------
# 3. Cleaning: explicit typing is critical here — sex/cp/target are coded as
#    small integers and would otherwise be silently treated as numeric.
# ------------------------------------------------------------------------------
section("3. Cleaning")
VARS_FACTOR  <- c("sex", "cp", "fbs", "restecg", "exang", "slope", "ca", "thal", "target")
VARS_NUMERIC <- c("age", "trestbps", "chol", "thalach", "oldpeak")

data_clean <- clean_dataset(data_raw, factors = VARS_FACTOR, numerics = VARS_NUMERIC,
                            drop_constant = qc$constantes$variable[qc$constantes$statut == "CONSTANTE"])

# Human-readable recoding + reference level (needed for interpretable odds ratios)
if (all(c("sex", "target") %in% names(data_clean))) {
  data_clean$sex <- recode_safe(data_clean$sex, c("0" = "Female", "1" = "Male"))
  data_clean$target <- recode_safe(data_clean$target,
                                   c("0" = "No", "1" = "Yes", "2" = "Yes", "3" = "Yes", "4" = "Yes"))
  data_clean$target <- stats::relevel(droplevels(data_clean$target), ref = "No")
}

data_clean <- handle_missing(data_clean, strategy = "median_mode")
cat("Cleaned data:", nrow(data_clean), "rows x", ncol(data_clean), "columns\n")

VARS <- detect_var_types(data_clean)
NUM_VARS <- setdiff(VARS$numeric, "target")
CAT_VARS <- setdiff(VARS$categorical, "target")

# ------------------------------------------------------------------------------
# 4. Exploratory data analysis
# ------------------------------------------------------------------------------
section("4. Exploratory data analysis")
for (v in utils::head(NUM_VARS, 3)) {
  p <- plot_numeric(data_clean, v)
  if (!is.null(p)) save_plot(p, paste0("04_num_", v), dirs, width = 10, height = 7)
}
p_age_by_target <- plot_group_compare(data_clean, "age", "target")
save_plot(p_age_by_target, "04_age_by_target", dirs)

desc_num <- describe_numeric(data_clean, NUM_VARS, by = "target")
save_table(desc_num, "04_descriptive_numeric_by_target", dirs)

# ------------------------------------------------------------------------------
# 5. Statistical tests (with multiple-testing correction)
# ------------------------------------------------------------------------------
section("5. Statistical tests")
tests_results <- run_statistical_tests(data_clean, NUM_VARS, CAT_VARS, "target")
print_table(tests_results[, c("variable", "test", "p_value_f", "p_ajustee_f", "significatif")])
save_table(tests_results, "05_statistical_tests", dirs)

# ------------------------------------------------------------------------------
# 6. Logistic regression (inference): adjusted odds ratios
# ------------------------------------------------------------------------------
section("6. Logistic regression (inference)")
predictors <- setdiff(names(data_clean), "target")
fit <- fit_logistic_model(data_clean, "target", predictors, select_aic = TRUE)
or_table <- odds_ratio_table(fit$model_selected)
save_table(or_table, "06_odds_ratios", dirs)

p_forest <- plot_forest_or(or_table)
if (!is.null(p_forest)) save_plot(p_forest, "06_forest_plot_or", dirs, height = 7)

# ------------------------------------------------------------------------------
# 7. Machine learning (prediction): train/test split, cross-validation, ROC/AUC
# ------------------------------------------------------------------------------
section("7. Machine learning: logistic regression classifier")
ml_data <- data_clean[stats::complete.cases(data_clean), , drop = FALSE]
ml <- train_ml_model(ml_data, "target", problem_type = "classification",
                     method = "logistic", positive_class = "Yes", seed = SEED)

p_roc <- NULL
p_cm  <- NULL
p_cal <- NULL
if (!is.null(ml$model)) {
  ev <- evaluate_classification(ml$predictions, ml$positive_class)
  print_table(ev$metrics)
  save_table(ev$metrics, "07_performance_metrics", dirs)

  if (!is.null(ev$roc)) {
    p_roc <- plot_roc_curve(ev$roc)
    save_plot(p_roc, "07_roc_curve", dirs, width = 7, height = 7)
  }
  p_cm <- plot_confusion_matrix(ev$confusion_matrix)
  save_plot(p_cm, "07_confusion_matrix", dirs, width = 7, height = 6)

  # Discrimination (AUC/ROC) is not the same property as calibration: a model
  # can rank patients correctly yet report systematically over/under-confident
  # probabilities. Always check both before treating a predicted probability
  # as a clinical risk (see docs/machine_learning.md).
  p_cal <- plot_calibration(ml$predictions, ml$positive_class)
  save_plot(p_cal, "07_calibration_plot", dirs, width = 7, height = 7)
}

# ------------------------------------------------------------------------------
# 8. Report (plain text + PDF)
# ------------------------------------------------------------------------------
section("8. Summary report")
report_metrics <- if (!is.null(ml$model)) ev$metrics else NULL
generate_report(file.path(dirs$reports, "summary_report.txt"),
                project_name = "Medical example - Heart Disease",
                data_type = "medical", data_source = "demo (UCI Heart Disease)",
                seed = SEED, data_raw = data_raw, data_final = data_clean,
                tests_results = tests_results, metrics = report_metrics)

generate_report_pdf(file.path(dirs$reports, "summary_report.pdf"),
                   project_name = "Medical example - Heart Disease",
                   data_type = "medical", data_source = "demo (UCI Heart Disease)",
                   seed = SEED, data_raw = data_raw, data_final = data_clean,
                   tests_results = tests_results, metrics = report_metrics,
                   figures = list("Age by outcome" = p_age_by_target,
                                  "Adjusted odds ratios" = p_forest,
                                  "ROC curve" = p_roc,
                                  "Confusion matrix" = p_cm,
                                  "Calibration plot" = p_cal))

cat("\nDone. Results written to:", normalizePath(dirs$root), "\n")
