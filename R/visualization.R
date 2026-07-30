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
  if (nrow(paires) == 0) {
    return(data.frame(var1 = character(0), var2 = character(0), r = numeric(0)))
  }
  data.frame(var1 = rownames(cor_mat)[paires[, 1]],
             var2 = colnames(cor_mat)[paires[, 2]],
             r = round(cor_mat[paires], 3))
}

#' Ridgeline plot: compare a numeric variable's distribution across many
#' groups
#'
#' Stacks one (partially overlapping) density curve per group on a single
#' axis — more readable than a facet grid of histograms once there are more
#' than ~4-5 groups (e.g. a biomarker measured at 6+ visit timepoints, or
#' across many patient subgroups). Falls back to overlapping density curves
#' if `ggridges` is not installed.
#'
#' @param df A data frame.
#' @param num_var Name of the numeric column.
#' @param group_var Name of the grouping column. If it is an ordered/leveled
#'   factor (e.g. visit order, severity), that order is preserved top-to-
#'   bottom.
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object, or `NULL` if `num_var`/`group_var` are not in
#'   `df`.
#' @export
plot_ridgeline <- function(df, num_var, group_var, palette = default_palette()) {
  if (!check_var(df, num_var) || !check_var(df, group_var)) return(NULL)
  d <- df[!is.na(df[[num_var]]) & !is.na(df[[group_var]]), ]
  d[[group_var]] <- as.factor(d[[group_var]])
  cols <- rep(palette, length.out = nlevels(d[[group_var]]))

  if (has_pkg("ggridges")) {
    ggplot2::ggplot(d, ggplot2::aes(x = .data[[num_var]], y = .data[[group_var]],
                                    fill = .data[[group_var]])) +
      ggridges::geom_density_ridges(alpha = .8, colour = "white", scale = 1.15) +
      ggplot2::scale_fill_manual(values = cols) +
      ggplot2::labs(title = paste("Distribution of", num_var, "by", group_var),
                    x = num_var, y = NULL) +
      ggplot2::theme(legend.position = "none")
  } else {
    ggplot2::ggplot(d, ggplot2::aes(x = .data[[num_var]], fill = .data[[group_var]])) +
      ggplot2::geom_density(alpha = .5) +
      ggplot2::scale_fill_manual(values = cols) +
      ggplot2::labs(title = paste("Distribution of", num_var, "by", group_var),
                    subtitle = "Install 'ggridges' for the stacked ridgeline layout",
                    x = num_var, y = "Density", fill = group_var)
  }
}

#' Lollipop chart: ranked values per category
#'
#' A decluttered alternative to a bar chart when categories are numerous or
#' values need to be strictly ranked (top biomarkers by effect size, genes
#' by fold-change, centres by inclusion count...). Combines `geom_segment()`
#' for the stem with `geom_point()` for the head.
#'
#' @param df A data frame.
#' @param cat_var Name of the categorical column (one lollipop per level).
#' @param value_var Name of the numeric column to plot.
#' @param top_n Keep only the `top_n` largest absolute values (default `20`;
#'   use `Inf` to keep all).
#' @param horizontal Draw horizontally (default `TRUE`, most readable with
#'   long category labels).
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object, or `NULL` if `cat_var`/`value_var` are not in
#'   `df`.
#' @export
plot_lollipop <- function(df, cat_var, value_var, top_n = 20, horizontal = TRUE,
                          palette = default_palette()) {
  if (!check_var(df, cat_var) || !check_var(df, value_var)) return(NULL)
  d <- df[!is.na(df[[cat_var]]) & !is.na(df[[value_var]]), c(cat_var, value_var)]
  names(d) <- c("categorie", "valeur")
  d <- d[order(-abs(d$valeur)), ]
  d <- utils::head(d, top_n)
  d$categorie <- stats::reorder(d$categorie, d$valeur)

  p <- ggplot2::ggplot(d, ggplot2::aes(x = categorie, y = valeur)) +
    ggplot2::geom_segment(ggplot2::aes(xend = categorie, y = 0, yend = valeur),
                          colour = palette[1], linewidth = 1) +
    ggplot2::geom_point(size = 3.2, colour = palette[2]) +
    ggplot2::labs(title = paste(value_var, "by", cat_var), x = NULL, y = value_var)

  if (isTRUE(horizontal)) p <- p + ggplot2::coord_flip()
  p
}

#' Dumbbell plot: paired before/after (or two-condition) comparison
#'
#' One dot per category for each of two values, connected by a segment — the
#' classic way to show a paired change (e.g. a biomarker before/after
#' treatment, or two treatment arms) without the visual clutter of a grouped
#' bar chart.
#'
#' @param df A data frame, one row per category.
#' @param cat_var Name of the categorical column (e.g. patient ID, gene).
#' @param value_var1,value_var2 Names of the two numeric columns to compare.
#' @param label1,label2 Legend labels for `value_var1`/`value_var2`.
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object, or `NULL` if any of the required columns are
#'   missing from `df`.
#' @export
plot_dumbbell <- function(df, cat_var, value_var1, value_var2,
                          label1 = value_var1, label2 = value_var2,
                          palette = default_palette()) {
  if (!check_var(df, cat_var) || !check_var(df, value_var1) || !check_var(df, value_var2)) {
    return(NULL)
  }
  d <- df[!is.na(df[[value_var1]]) & !is.na(df[[value_var2]]), ]
  d[[cat_var]] <- stats::reorder(as.factor(d[[cat_var]]), d[[value_var2]])
  cols <- stats::setNames(palette[1:2], c(label1, label2))

  ggplot2::ggplot(d, ggplot2::aes(y = .data[[cat_var]])) +
    ggplot2::geom_segment(ggplot2::aes(x = .data[[value_var1]], xend = .data[[value_var2]],
                                       yend = .data[[cat_var]]),
                          colour = "grey65", linewidth = 1) +
    ggplot2::geom_point(ggplot2::aes(x = .data[[value_var1]], colour = label1), size = 3) +
    ggplot2::geom_point(ggplot2::aes(x = .data[[value_var2]], colour = label2), size = 3) +
    ggplot2::scale_colour_manual(values = cols) +
    ggplot2::labs(title = paste(label1, "vs", label2), x = NULL, y = NULL, colour = NULL)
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
