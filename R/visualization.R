# ==============================================================================
# R/visualization.R
# ------------------------------------------------------------------------------
# Publication-oriented visualisations that don't belong to a single pipeline
# step: correlation heatmap (section 15) and the annotated multi-panel
# gallery (section 13) of templates/analyse_donnees_template.R.
#
# ggplot2 layering reminder kept from the template:
#   ggplot(data, aes(...))     <- data + aesthetic mappings
#     + geom_*()                <- geometric representation
#     + stat_*() / geom_smooth() <- statistical layer (trend, CI)
#     + scale_*()               <- scales (colours, axes)
#     + facet_*()               <- small multiples
#     + labs() + theme()        <- labelling and styling
# ==============================================================================

#' Correlation matrix heatmap with significance stars
#'
#' @param df A data frame of numeric columns.
#' @param method Correlation method: `"pearson"` or `"spearman"`.
#' @param alpha Significance threshold used for the stars.
#' @param palette Colour vector, see [default_palette()]. Only the first two
#'   colours are used (low/high ends of the diverging scale).
#'
#' @return A ggplot object.
#' @export
plot_correlation_heatmap <- function(df, method = "spearman", alpha = 0.05,
                                     palette = default_palette()) {
  cor_mat <- stats::cor(df, use = "pairwise.complete.obs", method = method)
  cor_p   <- cor_pvalues(df, method = method)

  df_cor <- as.data.frame(as.table(cor_mat))
  names(df_cor) <- c("var1", "var2", "r")
  df_cor$p <- as.vector(cor_p)
  df_cor$etiquette <- paste0(round(df_cor$r, 2), "\n",
                             ifelse(df_cor$p < alpha, as.character(signif_stars(df_cor$p)), ""))

  ggplot2::ggplot(df_cor, ggplot2::aes(var1, var2, fill = r)) +
    ggplot2::geom_tile(colour = "white") +
    ggplot2::geom_text(ggplot2::aes(label = etiquette), size = 3) +
    ggplot2::scale_fill_gradient2(low = palette[1], mid = "white", high = palette[2],
                                  midpoint = 0, limits = c(-1, 1)) +
    ggplot2::labs(title = paste0("Correlation matrix (", method, ")"),
                  subtitle = "* p<0.05  ** p<0.01  *** p<0.001",
                  x = NULL, y = NULL, fill = "r") +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1))
}

#' Identify strongly correlated variable pairs (multicollinearity alert)
#'
#' @param df A data frame of numeric columns.
#' @param method Correlation method: `"pearson"` or `"spearman"`.
#' @param threshold Absolute correlation above which a pair is flagged
#'   (default `0.8`).
#'
#' @return A data frame with `var1`, `var2`, `r`; empty if no pair exceeds
#'   `threshold`.
#' @export
flag_multicollinearity <- function(df, method = "spearman", threshold = 0.8) {
  cor_mat <- stats::cor(df, use = "pairwise.complete.obs", method = method)
  paires <- which(abs(cor_mat) > threshold & upper.tri(cor_mat), arr.ind = TRUE)
  if (nrow(paires) == 0) return(data.frame(var1 = character(0), var2 = character(0), r = numeric(0)))
  data.frame(var1 = rownames(cor_mat)[paires[, 1]],
             var2 = colnames(cor_mat)[paires[, 2]],
             r = round(cor_mat[paires], 3))
}

#' Bar chart of group means with standard-error bars
#'
#' Classic representation in experimental biology. Always state explicitly
#' in the caption what the error bars represent (here: SEM).
#'
#' @param df A data frame.
#' @param num_var Name of the numeric column to summarise.
#' @param group_var Name of the grouping column.
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object.
#' @export
plot_bar_error <- function(df, num_var, group_var, palette = default_palette()) {
  agg <- stats::aggregate(
    stats::as.formula(paste(num_var, "~", group_var)), data = df,
    FUN = function(x) c(moy = mean(x), sem = stats::sd(x) / sqrt(length(x))))
  agg <- do.call(data.frame, agg)
  names(agg) <- c("groupe", "moyenne", "sem")

  ggplot2::ggplot(agg, ggplot2::aes(x = groupe, y = moyenne, fill = groupe)) +
    ggplot2::geom_col(width = .6, alpha = .9) +
    ggplot2::geom_errorbar(ggplot2::aes(ymin = moyenne - sem, ymax = moyenne + sem),
                           width = .15, linewidth = .8) +
    ggplot2::scale_fill_manual(values = palette) +
    ggplot2::labs(title = paste("Mean", num_var, "by group"),
                  subtitle = "Error bars = standard error of the mean (SEM)",
                  x = NULL, y = num_var) +
    ggplot2::theme(legend.position = "none")
}
