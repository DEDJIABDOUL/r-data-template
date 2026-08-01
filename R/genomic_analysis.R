# ==============================================================================
# R/genomic_analysis.R
# ------------------------------------------------------------------------------
# High-dimensional (p >> n) omics data pipeline, extracted from section 22 of
# templates/analyse_donnees_template.R: filtering, PCA quality control,
# differential expression, and the associated plots.
#
# SPECIFICS OF OMICS DATA (kept from the template):
#   1. HIGH DIMENSION: e.g. 20,000 genes for 30 samples. Classical methods
#      overfit; regularisation and borrowing information across genes
#      (limma's empirical Bayes) is required.
#   2. MULTIPLE TESTING: 20,000 tests at alpha = 0.05 yields ~1,000 false
#      positives by chance. FDR correction (Benjamini-Hochberg) is MANDATORY.
#   3. NORMALISATION is required before any comparison (sequencing depth,
#      batch effects). Never compare raw counts directly.
#   4. BATCH EFFECTS: check via PCA that samples do not separate by
#      processing date/batch rather than by condition.
#   5. MATRIX ORIENTATION: in bioinformatics, rows are genes/features and
#      columns are samples — the opposite of the usual statistics
#      convention (observations in rows).
# ==============================================================================

#' Filter out weakly expressed / invariant features
#'
#' @param expr_matrix Numeric matrix, features (genes) in rows, samples in
#'   columns.
#' @param mean_quantile Features with a row mean below this quantile of all
#'   row means are dropped (default `0.10`, i.e. bottom 10%).
#'
#' @return The filtered matrix.
#' @export
filter_low_expression <- function(expr_matrix, mean_quantile = 0.10) {
  keep <- rowMeans(expr_matrix) > stats::quantile(rowMeans(expr_matrix), mean_quantile) &
    apply(expr_matrix, 1, stats::var) > 0
  expr_matrix[keep, , drop = FALSE]
}

#' Defensive log2 normalisation
#'
#' Applies `log2(x + 1)` only if the data appears to still be on the raw
#' count/intensity scale (max value > 100). Already-logged data (e.g.
#' microarray, or DESeq2/edgeR-normalised RNA-seq) is returned unchanged.
#' For raw RNA-seq counts, prefer `edgeR::cpm(log = TRUE)` with TMM
#' normalisation, or DESeq2's VST/rlog.
#'
#' @param expr_matrix Numeric matrix, features in rows, samples in columns.
#'
#' @return The (possibly transformed) matrix.
#' @export
normalize_expression <- function(expr_matrix) {
  if (max(expr_matrix, na.rm = TRUE) > 100) log2(expr_matrix + 1) else expr_matrix
}

#' PCA-based quality control of omics samples
#'
#' @param expr_matrix Numeric matrix, features in rows, samples in columns
#'   (typically after [filter_low_expression()] and
#'   [normalize_expression()]).
#' @param sample_meta Data frame, one row per sample (same order/names as
#'   `colnames(expr_matrix)`), with at least a `condition` column.
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A list with `pca` (`prcomp` object on transposed matrix) and
#'   `plot` (ggplot object). Verify that samples separate by `condition`
#'   and not by an unwanted batch variable.
#' @export
run_pca_omics <- function(expr_matrix, sample_meta, palette = default_palette()) {
  pca <- stats::prcomp(t(expr_matrix), scale. = TRUE)
  ve  <- (pca$sdev^2) / sum(pca$sdev^2)
  df_pca <- data.frame(PC1 = pca$x[, 1], PC2 = pca$x[, 2], sample_meta)

  aes_args <- list(x = quote(PC1), y = quote(PC2), colour = quote(condition))
  p <- ggplot2::ggplot(df_pca, do.call(ggplot2::aes, aes_args)) +
    ggplot2::geom_point(size = 3.5, alpha = .85) +
    ggplot2::stat_ellipse(ggplot2::aes(group = condition), level = .95) +
    ggplot2::scale_colour_manual(values = palette) +
    ggplot2::labs(title = "Sample PCA",
                  subtitle = "QC check: separation should follow condition, not batch",
                  x = paste0("PC1 (", round(ve[1] * 100, 1), "%)"),
                  y = paste0("PC2 (", round(ve[2] * 100, 1), "%)"))
  list(pca = pca, plot = p)
}

#' Differential expression analysis
#'
#' Uses `limma` (empirical Bayes moderated t-statistics) when available;
#' otherwise falls back to a per-feature Welch t-test with BH correction
#' (less powerful, since it does not borrow information across features, but
#' illustrates the same principle without requiring Bioconductor).
#'
#' @param expr_matrix Numeric matrix, features in rows, samples in columns.
#' @param condition A factor (or coercible) aligned with
#'   `colnames(expr_matrix)`, giving the two-level condition to compare.
#' @param fdr_threshold Adjusted p-value threshold for significance.
#' @param lfc_threshold Absolute log2 fold-change threshold for significance.
#'
#' @return A data frame with `gene`, `logFC`, `AveExpr` (mean log-expression
#'   across all samples, needed by [plot_ma()]), `P.Value`, `adj.P.Val`,
#'   `significatif`, `regulation` (`"Up-regulated"` / `"Down-regulated"` /
#'   `"Not significant"`), sorted by adjusted p-value.
#' @export
differential_expression <- function(expr_matrix, condition, fdr_threshold = 0.05,
                                    lfc_threshold = 1) {
  condition <- factor(condition)

  if (has_pkg("limma")) {
    design <- stats::model.matrix(~ condition)
    fit <- limma::lmFit(expr_matrix, design)
    fit <- limma::eBayes(fit)
    res_de <- limma::topTable(fit, coef = 2, number = Inf, adjust.method = "BH")
    res_de$gene <- rownames(res_de)
  } else {
    pvals <- apply(expr_matrix, 1, function(g) {
      tryCatch(stats::t.test(g ~ condition)$p.value, error = function(e) NA_real_)
    })
    lfc <- apply(expr_matrix, 1, function(g) diff(tapply(g, condition, mean)))
    # AveExpr: mean log-expression across all samples, regardless of condition -
    # the x-axis of plot_ma(). limma's topTable() already provides this column;
    # computed explicitly here so the fallback path exposes the same interface.
    ave_expr <- rowMeans(expr_matrix)
    res_de <- data.frame(gene = rownames(expr_matrix), logFC = lfc, AveExpr = ave_expr,
                         P.Value = pvals,
                         adj.P.Val = stats::p.adjust(pvals, method = "BH"), row.names = NULL)
  }

  res_de$significatif <- with(res_de, adj.P.Val < fdr_threshold & abs(logFC) > lfc_threshold)
  res_de$regulation <- with(res_de, ifelse(!significatif, "Not significant",
                                    ifelse(logFC > 0, "Up-regulated", "Down-regulated")))
  res_de[order(res_de$adj.P.Val), ]
}

#' Volcano plot of a differential-expression result
#'
#' @param res_de Result of [differential_expression()].
#' @param fdr_threshold,lfc_threshold Thresholds used to draw the reference
#'   lines (should match those used in [differential_expression()]).
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object.
#' @export
plot_volcano <- function(res_de, fdr_threshold = 0.05, lfc_threshold = 1,
                         palette = default_palette()) {
  ggplot2::ggplot(res_de, ggplot2::aes(x = logFC, y = -log10(P.Value), colour = regulation)) +
    ggplot2::geom_point(alpha = .65, size = 1.6) +
    ggplot2::geom_vline(xintercept = c(-lfc_threshold, lfc_threshold), linetype = "dashed",
                        colour = "grey45") +
    ggplot2::geom_hline(yintercept = -log10(0.05), linetype = "dashed", colour = "grey45") +
    ggplot2::scale_colour_manual(values = c(
      "Up-regulated" = palette[2], "Down-regulated" = palette[1], "Not significant" = "grey70"
    )) +
    ggplot2::labs(title = "Volcano plot",
                  subtitle = paste0(sum(res_de$significatif), " significant genes (FDR < ",
                                    fdr_threshold, ")"),
                  x = "log2 fold change", y = "-log10(p-value)", colour = NULL)
}

#' MA-plot of a differential-expression result
#'
#' Complements [plot_volcano()]: plots fold-change against average
#' expression instead of against significance. A volcano plot cannot reveal
#' whether the significant features are concentrated among weakly-expressed
#' genes — exactly the regime where a small absolute change produces an
#' inflated fold-change, and where sequencing-depth/normalisation artefacts
#' are most likely. If the significant points (coloured) cluster at the
#' low-`AveExpr` end rather than spreading across the expression range, treat
#' that as a signal to double-check filtering/normalisation before trusting
#' the differential-expression call.
#'
#' @param res_de Result of [differential_expression()] (needs the `AveExpr`
#'   column it provides).
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object.
#' @export
plot_ma <- function(res_de, palette = default_palette()) {
  ggplot2::ggplot(res_de, ggplot2::aes(x = AveExpr, y = logFC, colour = regulation)) +
    ggplot2::geom_point(alpha = .6, size = 1.6) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey40") +
    ggplot2::scale_colour_manual(values = c(
      "Up-regulated" = palette[2], "Down-regulated" = palette[1], "Not significant" = "grey70"
    )) +
    ggplot2::labs(title = "MA plot",
                  subtitle = paste("Significant genes concentrated at the low-expression end",
                                   "may indicate a technical artefact"),
                  x = "Average expression (log scale)", y = "log2 fold change", colour = NULL)
}

#' Histogram of raw p-values from a differential-expression result
#'
#' A standard, under-used diagnostic of whether the underlying statistical
#' model is well-specified. Under the null hypothesis, raw p-values are
#' uniformly distributed on `[0, 1]`; a differential-expression analysis with
#' real signal should show that uniform background plus a spike near 0 (the
#' true positives). A different shape is a warning sign, independent of and
#' complementary to what [plot_volcano()]/[plot_ma()] show:
#'   * a spike near **1** (or a dip near 0) suggests an anti-conservative-to-
#'     conservative model mismatch (e.g. an unmodelled batch effect, or the
#'     `condition ~ .` no-limma fallback path being applied to raw, un-
#'     normalised counts);
#'   * a **uniform histogram with no spike near 0** suggests little or no
#'     real signal — do not expect [differential_expression()]'s FDR
#'     correction to manufacture significant genes out of noise.
#'
#' @param res_de Result of [differential_expression()] (needs the `P.Value`
#'   column).
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object.
#' @export
plot_pvalue_histogram <- function(res_de, palette = default_palette()) {
  ggplot2::ggplot(res_de, ggplot2::aes(x = P.Value)) +
    ggplot2::geom_histogram(breaks = seq(0, 1, by = 0.05), fill = palette[1],
                            colour = "white", alpha = .85) +
    ggplot2::geom_hline(yintercept = nrow(res_de) / 20, linetype = "dashed", colour = "grey40") +
    ggplot2::labs(title = "Distribution of raw p-values",
                  subtitle = "Expect near-uniform + spike near 0 - dashed line: uniform reference",
                  x = "Raw p-value", y = "Number of features")
}

#' Manhattan-style plot of per-feature significance
#'
#' Classic genomics representation: every tested feature (gene, SNP, probe)
#' plotted by index on the x-axis and `-log10(p-value)` on the y-axis, with
#' a significance threshold line. Complements [plot_volcano()] when features
#' have a natural ordering (e.g. chromosome position) or when the panel is
#' large enough that a compact "how many features cross the threshold"
#' overview is more useful than fold-change.
#'
#' Assumes `res_de` rows are already in the desired left-to-right plotting
#' order (e.g. by chromosome/position) — reorder it beforehand if needed;
#' this function does not reorder rows itself.
#'
#' @param res_de Result of [differential_expression()] (or any data frame
#'   with `P.Value`, `adj.P.Val` and, optionally, a colouring column named in
#'   `group_var`).
#' @param group_var Optional column name used to colour/alternate features
#'   (e.g. chromosome). If `NULL`, features are coloured by
#'   `res_de$regulation` when present, else a single colour is used.
#' @param fdr_threshold Adjusted p-value threshold used to draw the
#'   significance line (drawn on the raw `-log10(p)` scale, at the largest
#'   raw p-value that is still significant at this FDR).
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object.
#' @export
plot_manhattan <- function(res_de, group_var = NULL, fdr_threshold = 0.05,
                           palette = default_palette()) {
  d <- res_de
  d$idx  <- seq_len(nrow(d))
  d$logp <- -log10(d$P.Value)

  seuil <- suppressWarnings(max(d$P.Value[d$adj.P.Val < fdr_threshold], na.rm = TRUE))
  colour_var <- if (!is.null(group_var) && group_var %in% names(d)) {
    group_var
  } else if ("regulation" %in% names(d)) {
    "regulation"
  } else {
    NULL
  }

  p <- ggplot2::ggplot(d, ggplot2::aes(x = idx, y = logp))
  p <- if (!is.null(colour_var)) {
    n_lvl <- length(unique(d[[colour_var]]))
    p + ggplot2::geom_point(ggplot2::aes(colour = .data[[colour_var]]), alpha = .75, size = 1.6) +
      ggplot2::scale_colour_manual(values = rep(palette, length.out = n_lvl))
  } else {
    p + ggplot2::geom_point(colour = palette[1], alpha = .75, size = 1.6)
  }

  if (is.finite(seuil)) {
    p <- p + ggplot2::geom_hline(yintercept = -log10(seuil), linetype = "dashed", colour = "grey40")
  }

  p + ggplot2::labs(title = "Manhattan plot: significance across features",
                    subtitle = paste0("Dashed line: FDR = ", fdr_threshold),
                    x = "Feature index", y = expression(-log[10](p)), colour = NULL)
}

#' Heatmap of the top differentially-expressed features
#'
#' Per-gene z-scores (row-wise centring/scaling) so every gene's expression
#' profile is displayed on the same colour scale.
#'
#' @param expr_matrix Numeric matrix, features in rows, samples in columns.
#' @param res_de Result of [differential_expression()].
#' @param n_genes Number of top significant genes to display.
#' @param palette Colour vector, see [default_palette()]. Only the first
#'   two colours are used (low/high ends).
#'
#' @return Invisibly, `NULL`; draws a base-R heatmap via `stats::heatmap()`.
#' @export
plot_heatmap_de <- function(expr_matrix, res_de, n_genes = 40, palette = default_palette()) {
  top_genes <- utils::head(res_de$gene[res_de$significatif], n_genes)
  if (length(top_genes) < 2) return(invisible(NULL))
  mat_heat <- expr_matrix[top_genes, , drop = FALSE]
  mat_heat <- t(scale(t(mat_heat)))
  stats::heatmap(mat_heat, scale = "none",
                 col = grDevices::colorRampPalette(c(palette[1], "white", palette[2]))(100),
                 main = "Differentially expressed genes (z-scores)")
  invisible(NULL)
}
