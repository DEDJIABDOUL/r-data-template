# ==============================================================================
# examples/genomic/analysis.R
# ------------------------------------------------------------------------------
# Genomic / omics workflow example, built on the R/ modules.
#
#   High-dimensional data -> QC -> Transformation -> PCA -> Clustering -> Multiple testing
#
# Data: SIMULATED expression matrix (2,000 features x 24 samples, genes in
# rows / samples in columns, the standard bioinformatics orientation). A
# signal is injected into 100 genes for the "Treated" condition so the
# differential-expression pipeline has something real to recover. No real
# genomic or patient data is used anywhere in this example.
#
# Run from the repository root:
#   Rscript examples/genomic/analysis.R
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
dirs <- create_project_dirs(file.path(root, "examples", "genomic", "results"))

# ------------------------------------------------------------------------------
# 1. Simulate a high-dimensional expression dataset
# ------------------------------------------------------------------------------
section("1. Simulate expression data")
n_genes <- 2000; n_samples <- 24
expr_matrix <- matrix(stats::rnorm(n_genes * n_samples, mean = 8, sd = 2),
                      nrow = n_genes, ncol = n_samples,
                      dimnames = list(paste0("Gene_", seq_len(n_genes)),
                                      paste0("Sample_", seq_len(n_samples))))
sample_meta <- data.frame(
  row.names = colnames(expr_matrix),
  condition = factor(rep(c("Control", "Treated"), each = n_samples / 2)),
  batch     = factor(rep(c("batch1", "batch2"), times = n_samples / 2))
)
genes_de <- 1:100
expr_matrix[genes_de, sample_meta$condition == "Treated"] <-
  expr_matrix[genes_de, sample_meta$condition == "Treated"] + 2
cat("Expression matrix:", nrow(expr_matrix), "genes x", ncol(expr_matrix), "samples\n")

# ------------------------------------------------------------------------------
# 2. Quality control: filter weakly-expressed / invariant genes
# ------------------------------------------------------------------------------
section("2. Quality control and filtering")
expr_filt <- filter_low_expression(expr_matrix, mean_quantile = 0.10)
cat("Genes kept:", nrow(expr_filt), "/", nrow(expr_matrix), "\n")

# ------------------------------------------------------------------------------
# 3. Normalisation
# ------------------------------------------------------------------------------
section("3. Normalisation")
expr_norm <- normalize_expression(expr_filt)

# ------------------------------------------------------------------------------
# 4. PCA: sample-level quality control (condition vs batch)
# ------------------------------------------------------------------------------
section("4. PCA (sample QC)")
pca_omics <- run_pca_omics(expr_norm, sample_meta)
save_plot(pca_omics$plot, "04_pca_samples", dirs)

# ------------------------------------------------------------------------------
# 5. Differential expression with multiple-testing correction
# ------------------------------------------------------------------------------
section("5. Differential expression")
res_de <- differential_expression(expr_norm, sample_meta$condition,
                                  fdr_threshold = 0.05, lfc_threshold = 1)
cat("Significant genes (FDR < 0.05, |log2FC| > 1):", sum(res_de$significatif), "\n")
cat("True positives recovered (of 100 injected):",
    sum(paste0("Gene_", genes_de) %in% res_de$gene[res_de$significatif]), "/ 100\n")
save_table(res_de, "05_differential_expression", dirs)

# ------------------------------------------------------------------------------
# 6. Volcano plot, MA-plot, p-value histogram and heatmap
# ------------------------------------------------------------------------------
# Three complementary diagnostics, not just the volcano plot: the MA-plot
# checks whether significant genes are concentrated among weakly-expressed
# features (possible technical artefact), and the p-value histogram checks
# whether the model itself looks well-specified (near-uniform + spike near 0).
section("6. Volcano plot, MA-plot, p-value histogram and heatmap")
p_volcano <- plot_volcano(res_de)
save_plot(p_volcano, "06_volcano_plot", dirs)
save_plot(plot_ma(res_de), "06_ma_plot", dirs)
save_plot(plot_pvalue_histogram(res_de), "06_pvalue_histogram", dirs)

grDevices::png(file.path(dirs$figures, "06_heatmap_top_genes.png"),
               width = 9 * 300, height = 9 * 300, res = 300)
plot_heatmap_de(expr_norm, res_de, n_genes = 40)
grDevices::dev.off()

# ------------------------------------------------------------------------------
# 7. Report (plain text + PDF)
# ------------------------------------------------------------------------------
section("7. Summary report")
generate_report(file.path(dirs$reports, "summary_report.txt"),
                project_name = "Genomic example - Simulated expression data",
                data_type = "genomic", data_source = "simulated", seed = SEED,
                data_raw = as.data.frame(expr_matrix), data_final = as.data.frame(expr_norm))

generate_report_pdf(file.path(dirs$reports, "summary_report.pdf"),
                   project_name = "Genomic example - Simulated expression data",
                   data_type = "genomic", data_source = "simulated", seed = SEED,
                   data_raw = as.data.frame(expr_matrix), data_final = as.data.frame(expr_norm),
                   figures = list("Sample PCA (QC)" = pca_omics$plot,
                                  "Volcano plot" = p_volcano,
                                  "MA plot" = plot_ma(res_de),
                                  "P-value histogram" = plot_pvalue_histogram(res_de)))

cat("\nDone. Results written to:", normalizePath(dirs$root), "\n")
