# ==============================================================================
# R/dimensionality_reduction.R
# ------------------------------------------------------------------------------
# PCA and unsupervised clustering, extracted from section 17 of
# templates/analyse_donnees_template.R.
#
# CRITICAL POINT (kept from the template): numeric variables MUST be
# centred and scaled (`scale. = TRUE`) when they are not on the same unit,
# otherwise the variable with the largest variance (e.g. cholesterol in
# mg/dL) artificially dominates the principal axes.
# ==============================================================================

#' Drop zero-variance columns from a numeric matrix/data frame, with a message
#'
#' Internal helper shared by [run_pca()], [run_kmeans()] and
#' [plot_kmeans_elbow()]. A constant column (e.g. a biomarker at floor/ceiling
#' for the whole cohort, or a covariate that became invariant after
#' subsetting) carries no information for PCA or clustering, but
#' `stats::prcomp(scale. = TRUE)` errors on it ("cannot rescale a
#' constant/zero column to unit variance") and `scale()` silently turns it
#' into `NaN`, which then makes `stats::kmeans()` fail with an opaque
#' "NA/NaN/Inf in foreign function call" — see the regression tests in
#' `tests/testthat/test-models.R`. Dropping it up front (rather than
#' crashing) mirrors the `variance > 0` filter already applied to omics data
#' in [filter_low_expression()].
#'
#' @param mat A numeric matrix or data frame.
#' @param context Short label used in the message (e.g. `"run_pca()"`), so
#'   it is traceable to its caller.
#'
#' @return `mat` with constant columns removed.
#' @keywords internal
.drop_constant_columns <- function(mat, context = "") {
  is_constant <- vapply(as.data.frame(mat), function(col) {
    v <- stats::var(col, na.rm = TRUE)
    !is.na(v) && v == 0
  }, logical(1))
  if (any(is_constant)) {
    message("[", context, "] Dropping constant column(s) (zero variance, no ",
            "information for PCA/clustering): ",
            paste(names(is_constant)[is_constant], collapse = ", "))
    mat <- mat[, !is_constant, drop = FALSE]
  }
  mat
}

#' Run a principal component analysis on numeric variables
#'
#' @param df A data frame of numeric columns (missing rows are dropped via
#'   listwise deletion before the PCA). When `scale = TRUE`, any remaining
#'   constant (zero-variance) column is also dropped first, with a
#'   `message()` naming it — otherwise `stats::prcomp(scale. = TRUE)` errors
#'   outright, since a constant column cannot be rescaled to unit variance.
#' @param center,scale Passed to `stats::prcomp()`. Default `TRUE`/`TRUE`.
#'
#' @return A list with `pca` (the `prcomp` object), `variance_table`
#'   (`composante`, `variance_pct`, `variance_cumulee`) and `complete_idx`
#'   (row indices of `df` that were used, for re-attaching metadata).
#' @export
run_pca <- function(df, center = TRUE, scale = TRUE) {
  idx <- which(stats::complete.cases(df))
  mat <- df[idx, , drop = FALSE]
  if (isTRUE(scale)) mat <- .drop_constant_columns(mat, context = "run_pca()")
  pca <- stats::prcomp(mat, center = center, scale. = scale)
  var_exp <- (pca$sdev^2) / sum(pca$sdev^2)

  variance_table <- data.frame(
    composante       = paste0("PC", seq_along(var_exp)),
    variance_pct     = round(var_exp * 100, 2),
    variance_cumulee = round(cumsum(var_exp) * 100, 2)
  )
  list(pca = pca, variance_table = variance_table, complete_idx = idx)
}

#' Scree plot (eigenvalue plot) of a PCA
#'
#' Kaiser's rule: keep components with an eigenvalue > 1, i.e. explained
#' variance greater than `100/p`%.
#'
#' @param variance_table Table produced by [run_pca()].
#' @param n_predictors Number of variables that went into the PCA (used to
#'   draw the Kaiser threshold line).
#' @param palette Colour vector, see [default_palette()].
#' @param top_n Number of components to display.
#'
#' @return A ggplot object.
#' @export
plot_pca_scree <- function(variance_table, n_predictors, palette = default_palette(),
                           top_n = 10) {
  vt <- utils::head(variance_table, top_n)
  ggplot2::ggplot(vt, ggplot2::aes(x = stats::reorder(composante, -variance_pct),
                                   y = variance_pct)) +
    ggplot2::geom_col(fill = palette[1]) +
    ggplot2::geom_line(ggplot2::aes(y = variance_cumulee, group = 1), colour = palette[2]) +
    ggplot2::geom_point(ggplot2::aes(y = variance_cumulee), colour = palette[2]) +
    ggplot2::geom_hline(yintercept = 100 / n_predictors, linetype = "dashed",
                        colour = "grey40") +
    ggplot2::labs(title = "Scree plot",
                  subtitle = "Bars: variance per axis | Line: cumulative variance",
                  x = NULL, y = "% of variance")
}

#' Plot individuals on the first two principal components
#'
#' @param pca_result Result of [run_pca()].
#' @param group Optional vector of group labels, aligned with
#'   `pca_result$complete_idx` (i.e. the same length/order as the original
#'   data frame, subset internally).
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object.
#' @export
plot_pca_individuals <- function(pca_result, group = NULL, palette = default_palette()) {
  pca <- pca_result$pca
  var_exp <- (pca$sdev^2) / sum(pca$sdev^2)
  scores <- as.data.frame(pca$x[, 1:2, drop = FALSE])
  names(scores) <- c("PC1", "PC2")
  scores$groupe <- if (!is.null(group)) group[pca_result$complete_idx] else "All"

  ggplot2::ggplot(scores, ggplot2::aes(PC1, PC2, colour = groupe)) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey80") +
    ggplot2::geom_vline(xintercept = 0, colour = "grey80") +
    ggplot2::geom_point(alpha = .75, size = 2.2) +
    ggplot2::stat_ellipse(level = .95, linewidth = .9) +
    ggplot2::scale_colour_manual(values = palette) +
    ggplot2::labs(title = "Principal component analysis",
                  subtitle = "95% confidence ellipses by group",
                  x = paste0("PC1 (", round(var_exp[1] * 100, 1), "%)"),
                  y = paste0("PC2 (", round(var_exp[2] * 100, 1), "%)"), colour = NULL)
}

#' Correlation circle (variable loadings on the first two components)
#'
#' @param pca_result Result of [run_pca()].
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object.
#' @export
plot_pca_variables <- function(pca_result, palette = default_palette()) {
  loadings <- as.data.frame(pca_result$pca$rotation[, 1:2, drop = FALSE])
  loadings$variable <- rownames(loadings)
  names(loadings)[1:2] <- c("PC1", "PC2")

  ggplot2::ggplot(loadings) +
    ggplot2::geom_segment(ggplot2::aes(x = 0, y = 0, xend = PC1, yend = PC2),
                          arrow = ggplot2::arrow(length = ggplot2::unit(.2, "cm")),
                          colour = palette[1]) +
    ggplot2::geom_text(ggplot2::aes(PC1, PC2, label = variable), vjust = -.6, size = 3.4) +
    ggplot2::labs(title = "Variable contributions to the first two axes", x = "PC1", y = "PC2")
}

#' K-means clustering with an elbow-method helper
#'
#' @param mat A numeric matrix or data frame (will be scaled internally). Any
#'   constant (zero-variance) column is dropped first, with a `message()`
#'   naming it — `scale()` would otherwise silently turn it into `NaN`,
#'   making `stats::kmeans()` fail with an opaque "NA/NaN/Inf in foreign
#'   function call" instead of a message that points at the actual cause.
#' @param k Number of clusters.
#' @param seed Random seed.
#' @param nstart Number of random starts for `stats::kmeans()`.
#'
#' @return A list with `km` (the `kmeans` object), `scaled_data` and
#'   `cluster` (factor of cluster assignments).
#' @export
run_kmeans <- function(mat, k = 3, seed = 123, nstart = 25) {
  mat <- .drop_constant_columns(stats::na.omit(mat), context = "run_kmeans()")
  mat_scaled <- scale(mat)
  set.seed(seed)
  km <- stats::kmeans(mat_scaled, centers = k, nstart = nstart)
  list(km = km, scaled_data = mat_scaled, cluster = factor(km$cluster))
}

#' Elbow plot: within-cluster inertia as a function of `k`
#'
#' @param mat A numeric matrix or data frame (will be scaled internally).
#'   See [run_kmeans()] regarding constant columns.
#' @param k_max Maximum number of clusters to try.
#' @param seed Random seed.
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object.
#' @export
plot_kmeans_elbow <- function(mat, k_max = 8, seed = 123, palette = default_palette()) {
  mat <- .drop_constant_columns(stats::na.omit(mat), context = "plot_kmeans_elbow()")
  mat_scaled <- scale(mat)
  set.seed(seed)
  inertie <- vapply(seq_len(k_max), function(k) {
    stats::kmeans(mat_scaled, centers = k, nstart = 25)$tot.withinss
  }, numeric(1))
  ggplot2::ggplot(data.frame(k = seq_len(k_max), inertie = inertie), ggplot2::aes(k, inertie)) +
    ggplot2::geom_line(colour = palette[1]) + ggplot2::geom_point(size = 2.5) +
    ggplot2::scale_x_continuous(breaks = seq_len(k_max)) +
    ggplot2::labs(title = "Elbow method: choosing the number of clusters",
                  x = "Number of clusters (k)", y = "Within-cluster inertia")
}
