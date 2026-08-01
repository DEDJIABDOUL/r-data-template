# ==============================================================================
# R/load_all.R
# ------------------------------------------------------------------------------
# Convenience loader: source() every module in R/ in dependency order.
#
# This project is a template collection, not an installable R package (see
# docs/project_structure.md for the rationale) — there is no DESCRIPTION/
# NAMESPACE, and functions are not attached via library(). To use them from
# any script:
#
#   source(here::here("R", "load_all.R"))
#   # or, without the 'here' package:
#   source("R/load_all.R")   # run from the repository root
#
# ==============================================================================

.r_data_modules <- c(
  "utils.R",                     # generic helpers (%||%, check_var, print_table(), ...)
  "config.R",                    # default_config(), default_palette(), theme_projet()
  "packages.R",                  # ensure_packages(), has_pkg(), package_groups()
  "import.R",                    # import_csv/excel/sql/rds/demo, import_data(), import_multi()
  "pipeline.R",                  # run_step(), pipeline_status() - error isolation + checkpointing
  "quality_control.R",           # quality_control()
  "cleaning.R",                  # convert_types(), recode_safe(), clean_dataset()
  "missing_data.R",              # summarise_missing(), impute_median_mode(), handle_missing()
  "outliers.R",                  # detect_outliers(), winsorize()
  "transformation.R",            # discretize_numeric(), log_transform()
  "eda.R",                       # explore_data(), plot_numeric/categorical/scatter/...
  "statistics.R",                # describe_numeric/categorical, test_*, run_statistical_tests()
  "visualization.R",             # plot_correlation_heatmap(), plot_bland_altman/waterfall/swimmer
  "multivariate.R",              # fit_logistic_model(), odds_ratio_table(), fit_linear_model()
  "dimensionality_reduction.R",  # run_pca(), plot_pca_*(), run_kmeans(), plot_kmeans_elbow()
  "machine_learning.R",          # train_ml_model(), plot_variable_importance()
  "model_evaluation.R",          # evaluate_classification/regression, brier_score(), calibration
  "survival_analysis.R",         # fit_kaplan_meier(), fit_cox_model(), ...
  "genomic_analysis.R",          # filter_low_expression(), differential_expression(), plot_ma()
  "export.R"                     # save_plot(), save_table(), generate_report/_pdf()
)

.r_data_find_self <- function() {
  # Search every frame on the call stack (not just the immediate caller) for
  # the `ofile` of the source() call that is evaluating this file. A single
  # sys.frame(1) lookup is not robust: it breaks when load_all.R is sourced
  # from inside another evaluation context (e.g. a knitr chunk), which adds
  # extra frames between the top-level source() call and this code.
  for (i in rev(seq_len(sys.nframe()))) {
    ofile <- sys.frame(i)$ofile
    if (!is.null(ofile) && nzchar(ofile)) return(dirname(ofile))
  }
  NULL
}

.r_data_root <- tryCatch(.r_data_find_self(), error = function(e) NULL)
if (is.null(.r_data_root) || !nzchar(.r_data_root)) .r_data_root <- "R"

for (.f in .r_data_modules) source(file.path(.r_data_root, .f))
rm(.r_data_modules, .r_data_root, .f, .r_data_find_self)
