# ==============================================================================
# examples/biological/analysis.R
# ------------------------------------------------------------------------------
# Biological / experimental workflow example, built on the R/ modules.
#
#   Experimental data -> QC -> Group comparison -> Statistics -> PCA -> Clustering
#
# Data: SIMULATED. Four continuous biomarkers measured in three experimental
# groups (Control, Treatment A, Treatment B), with an injected group effect
# on two of the four biomarkers so the statistical tests and the PCA/
# clustering below have a real signal to recover. No real biological or
# patient data is used anywhere in this example.
#
# Run from the repository root:
#   Rscript examples/biological/analysis.R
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
dirs <- create_project_dirs(file.path(root, "examples", "biological", "results"))

# ------------------------------------------------------------------------------
# 1. Simulate an experimental dataset
# ------------------------------------------------------------------------------
section("1. Simulate experimental data")
simulate_biological_data <- function(n_per_group = 25, seed = 123) {
  set.seed(seed)
  groups <- rep(c("Control", "Treatment_A", "Treatment_B"), each = n_per_group)
  n <- length(groups)
  effect_a <- ifelse(groups == "Treatment_A", 2.5, 0)
  effect_b <- ifelse(groups == "Treatment_B", 4.0, 0)
  data.frame(
    sample_id  = paste0("S", sprintf("%03d", seq_len(n))),
    condition  = factor(groups, levels = c("Control", "Treatment_A", "Treatment_B")),
    batch      = factor(sample(c("batch1", "batch2"), n, replace = TRUE)),
    biomarker_1 = rnorm(n, mean = 10 + effect_a + effect_b, sd = 2),   # affected by both treatments
    biomarker_2 = rnorm(n, mean = 5 - 0.5 * effect_a, sd = 1.2),       # mildly affected by A
    biomarker_3 = rnorm(n, mean = 20, sd = 3),                        # no group effect (noise)
    biomarker_4 = rnorm(n, mean = 50 + effect_b, sd = 5)               # affected by B only
  )
}
data_raw <- simulate_biological_data(n_per_group = 25, seed = SEED)
cat("Raw data:", nrow(data_raw), "rows x", ncol(data_raw), "columns\n")

# ------------------------------------------------------------------------------
# 2. Quality control
# ------------------------------------------------------------------------------
section("2. Quality control")
biomarker_vars <- grep("^biomarker_", names(data_raw), value = TRUE)
qc <- quality_control(data_raw)
out_qc <- detect_outliers(data_raw[, biomarker_vars, drop = FALSE], method = "iqr")
print_table(out_qc)
save_table(out_qc, "02_outliers", dirs)

# ------------------------------------------------------------------------------
# 3. Group comparison (violin/boxplot + adaptive statistical tests)
# ------------------------------------------------------------------------------
section("3. Group comparison")
for (v in biomarker_vars) {
  p <- plot_group_compare(data_raw, v, "condition", add_test = FALSE)
  save_plot(p, paste0("03_group_", v), dirs)
}
p_bar <- plot_bar_error(data_raw, "biomarker_1", "condition")
save_plot(p_bar, "03_bar_error_biomarker_1", dirs)

# ------------------------------------------------------------------------------
# 4. Adaptive statistics across the 3 groups (ANOVA/Kruskal-Wallis as needed)
# ------------------------------------------------------------------------------
section("4. Statistical tests")
tests_results <- run_statistical_tests(data_raw, biomarker_vars, character(0), "condition")
print_table(tests_results[, c("variable", "test", "p_value_f", "p_ajustee_f", "significatif")])
save_table(tests_results, "04_statistical_tests", dirs)

# ------------------------------------------------------------------------------
# 5. Correlation structure
# ------------------------------------------------------------------------------
section("5. Correlation")
p_cor <- plot_correlation_heatmap(data_raw[, biomarker_vars, drop = FALSE], method = "pearson")
save_plot(p_cor, "05_correlation_heatmap", dirs)

# ------------------------------------------------------------------------------
# 6. PCA and unsupervised clustering
# ------------------------------------------------------------------------------
section("6. PCA and clustering")
pca <- run_pca(data_raw[, biomarker_vars, drop = FALSE])
save_table(pca$variance_table, "06_pca_variance", dirs)
p_pca_individuals <- plot_pca_individuals(pca, group = data_raw$condition)
save_plot(plot_pca_scree(pca$variance_table, n_predictors = length(biomarker_vars)),
         "06_pca_scree", dirs)
save_plot(p_pca_individuals, "06_pca_individuals", dirs)
save_plot(plot_pca_variables(pca), "06_pca_variables", dirs)

km <- run_kmeans(data_raw[, biomarker_vars, drop = FALSE], k = 3, seed = SEED)
save_plot(plot_kmeans_elbow(data_raw[, biomarker_vars, drop = FALSE], seed = SEED),
         "06_kmeans_elbow", dirs)
cat("\nCluster assignment vs true condition:\n")
print(table(cluster = km$cluster, condition = data_raw$condition))

# ------------------------------------------------------------------------------
# 7. Report (plain text + PDF)
# ------------------------------------------------------------------------------
section("7. Summary report")
generate_report(file.path(dirs$reports, "summary_report.txt"),
                project_name = "Biological example - Simulated experiment",
                data_type = "biological", data_source = "simulated", seed = SEED,
                data_raw = data_raw, data_final = data_raw, tests_results = tests_results)

generate_report_pdf(file.path(dirs$reports, "summary_report.pdf"),
                   project_name = "Biological example - Simulated experiment",
                   data_type = "biological", data_source = "simulated", seed = SEED,
                   data_raw = data_raw, data_final = data_raw, tests_results = tests_results,
                   figures = list("Correlation heatmap" = p_cor,
                                  "PCA - individuals" = p_pca_individuals))

cat("\nDone. Results written to:", normalizePath(dirs$root), "\n")
