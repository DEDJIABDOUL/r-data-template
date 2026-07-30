# ==============================================================================
# R/eda.R
# ------------------------------------------------------------------------------
# Automated exploratory data analysis, extracted from sections 05 and 11 of
# templates/analyse_donnees_template.R.
#
#   Numeric variable          -> histogram + density + boxplot + Q-Q plot
#   Categorical variable      -> bar chart with counts/percentages
#   Numeric x Numeric         -> scatter plot + regression line + CI
#   Numeric x Categorical     -> violin + boxplot + jitter, with test p-value
#   Categorical x Categorical -> stacked/filled bar chart
# ==============================================================================

#' Produce an initial diagnostic summary of a dataset
#'
#' @param df A data frame.
#'
#' @return Invisibly, a list with `resume` (per-variable summary data
#'   frame), `meta` (dataset-level counts) and `types` (see
#'   [detect_var_types()]).
#' @export
explore_data <- function(df) {
  vt <- detect_var_types(df)

  resume <- data.frame(
    variable      = names(df),
    type          = vapply(df, function(x) class(x)[1], character(1)),
    n_valides     = vapply(df, function(x) sum(!is.na(x)), integer(1)),
    n_manquants   = vapply(df, function(x) sum(is.na(x)), integer(1)),
    pct_manquants = round(vapply(df, function(x) mean(is.na(x)), numeric(1)) * 100, 2),
    n_uniques     = vapply(df, function(x) length(unique(stats::na.omit(x))), integer(1)),
    row.names     = NULL
  )
  resume$moyenne <- vapply(df, function(x) {
    if (is.numeric(x)) round(mean(x, na.rm = TRUE), 3) else NA_real_
  }, numeric(1))
  resume$mediane <- vapply(df, function(x) {
    if (is.numeric(x)) round(stats::median(x, na.rm = TRUE), 3) else NA_real_
  }, numeric(1))
  resume$ecart_type <- vapply(df, function(x) {
    if (is.numeric(x)) round(stats::sd(x, na.rm = TRUE), 3) else NA_real_
  }, numeric(1))

  meta <- list(
    n_lignes        = nrow(df),
    n_colonnes      = ncol(df),
    n_numeriques    = length(vt$numeric),
    n_categorielles = length(vt$categorical),
    n_temporelles   = length(vt$date),
    n_doublons      = sum(duplicated(df)),
    total_NA        = sum(is.na(df)),
    pct_NA_global   = round(mean(is.na(df)) * 100, 2)
  )

  invisible(list(resume = resume, meta = meta, types = vt))
}

#' Plot the distribution of a numeric variable
#'
#' Combines a histogram, a density plot, a boxplot and a Q-Q plot into a
#' single 2x2 panel (via `patchwork`, when available).
#'
#' @param df A data frame.
#' @param var Name of the numeric column to plot.
#' @param bins Number of histogram bins.
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot/patchwork object, or `NULL` if `var` is not in `df`.
#' @export
plot_numeric <- function(df, var, bins = 30, palette = default_palette()) {
  if (!check_var(df, var)) return(NULL)
  x <- df[[var]]

  p_hist <- ggplot2::ggplot(df, ggplot2::aes(x = .data[[var]])) +
    ggplot2::geom_histogram(bins = bins, fill = palette[1], colour = "white", alpha = .85) +
    ggplot2::geom_vline(xintercept = mean(x, na.rm = TRUE),
                        colour = palette[2], linetype = "dashed", linewidth = 1) +
    ggplot2::labs(title = paste("Distribution of", var), y = "Count",
                  subtitle = "Dashed line = mean")

  p_dens <- ggplot2::ggplot(df, ggplot2::aes(x = .data[[var]])) +
    ggplot2::geom_density(fill = palette[3], alpha = .5) +
    ggplot2::labs(title = paste("Density of", var), y = "Density")

  p_box <- ggplot2::ggplot(df, ggplot2::aes(y = .data[[var]])) +
    ggplot2::geom_boxplot(fill = palette[5], width = .4, outlier.colour = palette[2]) +
    ggplot2::labs(title = paste("Boxplot of", var)) +
    ggplot2::theme(axis.text.x = ggplot2::element_blank())

  p_qq <- ggplot2::ggplot(df, ggplot2::aes(sample = .data[[var]])) +
    ggplot2::stat_qq(colour = palette[1]) + ggplot2::stat_qq_line(colour = palette[2]) +
    ggplot2::labs(title = "Q-Q plot (normality)", x = "Theoretical quantiles",
                  y = "Observed quantiles")

  if (has_pkg("patchwork")) {
    (p_hist + p_dens) / (p_box + p_qq) +
      patchwork::plot_annotation(
        title = paste("Univariate analysis:", var),
        theme = ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", size = 15)))
  } else {
    p_hist
  }
}

#' Plot the distribution of a categorical variable
#'
#' @param df A data frame.
#' @param var Name of the categorical column to plot.
#' @param show_pct Show percentages alongside counts on bar labels.
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object, or `NULL` if `var` is not in `df`.
#' @export
plot_categorical <- function(df, var, show_pct = TRUE, palette = default_palette()) {
  if (!check_var(df, var)) return(NULL)
  tb <- as.data.frame(table(df[[var]]))
  names(tb) <- c("modalite", "effectif")
  tb$pct <- round(tb$effectif / sum(tb$effectif) * 100, 1)
  tb$etiquette <- if (show_pct) paste0(tb$effectif, "\n(", tb$pct, "%)") else tb$effectif

  ggplot2::ggplot(tb, ggplot2::aes(x = stats::reorder(modalite, -effectif),
                                   y = effectif, fill = modalite)) +
    ggplot2::geom_col(alpha = .9) +
    ggplot2::geom_text(ggplot2::aes(label = etiquette), vjust = -0.3, size = 3.5) +
    ggplot2::scale_fill_manual(values = rep(palette, length.out = nrow(tb))) +
    ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(0, .18))) +
    ggplot2::labs(title = paste("Distribution of", var), x = NULL, y = "Count") +
    ggplot2::theme(legend.position = "none")
}

#' Scatter plot between two numeric variables, with regression line
#'
#' @param df A data frame.
#' @param x,y Names of the two numeric columns.
#' @param group Optional grouping column name (one regression line per
#'   group).
#' @param method Smoothing method forwarded to `ggplot2::geom_smooth()`.
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object, or `NULL` if `x`/`y` are not in `df`.
#' @export
plot_scatter <- function(df, x, y, group = NULL, method = "lm", palette = default_palette()) {
  if (!check_var(df, x) || !check_var(df, y)) return(NULL)
  r <- stats::cor(df[[x]], df[[y]], use = "complete.obs", method = "pearson")

  p <- ggplot2::ggplot(df, ggplot2::aes(x = .data[[x]], y = .data[[y]]))
  if (check_var(df, group)) {
    p <- p + ggplot2::geom_point(ggplot2::aes(colour = .data[[group]]), alpha = .7, size = 2) +
      ggplot2::geom_smooth(ggplot2::aes(colour = .data[[group]], fill = .data[[group]]),
                           method = method, formula = y ~ x, se = TRUE, alpha = .15) +
      ggplot2::scale_colour_manual(values = palette) +
      ggplot2::scale_fill_manual(values = palette)
  } else {
    p <- p + ggplot2::geom_point(colour = palette[1], alpha = .65, size = 2) +
      ggplot2::geom_smooth(method = method, formula = y ~ x, se = TRUE,
                           colour = palette[2], fill = palette[2], alpha = .15)
  }
  p + ggplot2::labs(
    title    = paste("Relationship between", x, "and", y),
    subtitle = paste0("Pearson correlation r = ", round(r, 3)))
}

#' Compare a numeric variable across groups (violin + boxplot + jitter)
#'
#' @param df A data frame.
#' @param num_var Name of the numeric column.
#' @param group_var Name of the grouping (categorical) column.
#' @param add_test Annotate the plot subtitle with a Mann-Whitney
#'   (2 groups) or Kruskal-Wallis (3+ groups) p-value.
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object, or `NULL` if `num_var`/`group_var` are not in
#'   `df`.
#' @export
plot_group_compare <- function(df, num_var, group_var, add_test = TRUE,
                               palette = default_palette()) {
  if (!check_var(df, num_var) || !check_var(df, group_var)) return(NULL)
  d <- df[!is.na(df[[num_var]]) & !is.na(df[[group_var]]), ]
  d[[group_var]] <- droplevels(as.factor(d[[group_var]]))

  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data[[group_var]], y = .data[[num_var]],
                                       fill = .data[[group_var]])) +
    ggplot2::geom_violin(alpha = .35, trim = FALSE) +
    ggplot2::geom_boxplot(width = .18, outlier.shape = NA, alpha = .9) +
    ggplot2::geom_jitter(width = .10, alpha = .35, size = 1.4) +
    ggplot2::scale_fill_manual(values = palette) +
    ggplot2::labs(title = paste(num_var, "by", group_var), x = group_var) +
    ggplot2::theme(legend.position = "none")

  if (add_test) {
    k <- nlevels(d[[group_var]])
    pv <- tryCatch({
      if (k == 2) stats::wilcox.test(d[[num_var]] ~ d[[group_var]])$p.value
      else stats::kruskal.test(d[[num_var]] ~ d[[group_var]])$p.value
    }, error = function(e) NA_real_)
    if (!is.na(pv)) {
      lab <- paste0(if (k == 2) "Mann-Whitney: p = " else "Kruskal-Wallis: p = ",
                    format_p(pv))
      p <- p + ggplot2::labs(subtitle = lab)
    }
  }
  p
}

#' Association plot between two categorical variables
#'
#' @param df A data frame.
#' @param var1,var2 Names of the two categorical columns.
#' @param position `"fill"` (proportions) or `"stack"` (counts).
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object, or `NULL` if `var1`/`var2` are not in `df`.
#' @export
plot_cat_cat <- function(df, var1, var2, position = "fill", palette = default_palette()) {
  if (!check_var(df, var1) || !check_var(df, var2)) return(NULL)
  ggplot2::ggplot(df[!is.na(df[[var1]]) & !is.na(df[[var2]]), ],
                  ggplot2::aes(x = .data[[var1]], fill = .data[[var2]])) +
    ggplot2::geom_bar(position = position, alpha = .9) +
    ggplot2::scale_fill_manual(values = palette) +
    ggplot2::scale_y_continuous(
      labels = if (position == "fill") scales::percent else scales::waiver()) +
    ggplot2::labs(title = paste(var2, "by", var1), x = var1,
                  y = if (position == "fill") "Proportion" else "Count", fill = var2)
}
