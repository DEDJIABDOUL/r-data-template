# ==============================================================================
# R/model_evaluation.R
# ------------------------------------------------------------------------------
# Predictive performance metrics and diagnostic plots, extracted from
# sections 19 and 20 of templates/analyse_donnees_template.R.
#
# CLASSIFICATION - definitions (TP/TN/FP/FN):
#   Accuracy    = (TP+TN)/N     proportion of correct decisions.
#                 WARNING: misleading with imbalanced classes.
#   Sensitivity = TP/(TP+FN)    ability to detect positives (recall)
#   Specificity = TN/(TN+FP)    ability to rule out negatives
#   Precision   = TP/(TP+FP)    positive predictive value
#   F1          = harmonic mean of precision and recall
#   AUC         = probability that a random positive scores higher than a
#                 random negative. 0.5 = chance | >0.8 = good | >0.9 = excellent
#   Kappa       = chance-corrected agreement
#
# REGRESSION:
#   RMSE = root mean squared error (same unit as Y, penalises large errors)
#   MAE  = mean absolute error (more robust to outliers)
#   R2   = proportion of variance explained
# ==============================================================================

#' Brier score for a classification model's predicted probabilities
#'
#' Mean squared difference between the predicted probability of
#' `positive_class` and the actual outcome (1 if observed, 0 otherwise).
#' Lower is better: `0` is perfect, `0.25` is what a coin-flip predictor
#' (probability `0.5` for everyone) scores on a balanced outcome. Unlike
#' AUC, which measures only discrimination (whether positives rank above
#' negatives), the Brier score also penalises poor calibration — see
#' [plot_calibration()].
#'
#' @param predictions Data frame with `observe`, `probabilite`, as produced
#'   by [train_ml_model()].
#' @param positive_class The positive class level (must match one of
#'   `levels(predictions$observe)`).
#'
#' @return A single numeric value.
#' @export
brier_score <- function(predictions, positive_class) {
  obs <- as.numeric(predictions$observe == positive_class)
  mean((predictions$probabilite - obs)^2)
}

#' Evaluate a classification model's predictions
#'
#' @param predictions Data frame with `observe`, `predit`, `probabilite`
#'   (the predicted probability of `positive_class`), as produced by
#'   [train_ml_model()].
#' @param positive_class The positive class level (must match one of
#'   `levels(predictions$observe)`).
#'
#' @return A list with `confusion_matrix` (`caret::confusionMatrix` object),
#'   `metrics` (data frame, including the Brier score - see
#'   [brier_score()]/[plot_calibration()] for whether the predicted
#'   probabilities themselves are trustworthy, not just their ranking),
#'   `roc` (a `pROC::roc` object, if `pROC` is available, else `NULL`).
#' @export
evaluate_classification <- function(predictions, positive_class) {
  if (!has_pkg("caret")) stop("Package 'caret' is required.")
  cm <- caret::confusionMatrix(predictions$predit, predictions$observe, positive = positive_class)

  roc_obj <- NULL
  auc_val <- NA_real_
  if (has_pkg("pROC")) {
    # `levels = c(control, case)` must be derived from `positive_class`, not
    # from the factor's own (typically alphabetical) level order: otherwise
    # the ROC direction/AUC silently inverts whenever `positive_class` isn't
    # alphabetically last - exactly the failure mode `positive_class` exists
    # to prevent (see R/machine_learning.R::train_ml_model()).
    negative_class <- setdiff(levels(predictions$observe), positive_class)
    roc_obj <- pROC::roc(response = predictions$observe, predictor = predictions$probabilite,
                         levels = c(negative_class, positive_class), direction = "<", quiet = TRUE)
    auc_val <- as.numeric(pROC::auc(roc_obj))
  }

  metrics <- data.frame(
    metrique = c("Accuracy", "Kappa", "Sensitivity", "Specificity",
                 "Precision (PPV)", "NPV", "F1", "Balanced Accuracy", "AUC", "Brier score"),
    valeur = round(c(
      cm$overall["Accuracy"], cm$overall["Kappa"],
      cm$byClass["Sensitivity"], cm$byClass["Specificity"],
      cm$byClass["Pos Pred Value"], cm$byClass["Neg Pred Value"],
      cm$byClass["F1"], cm$byClass["Balanced Accuracy"], auc_val,
      brier_score(predictions, positive_class)), 4),
    row.names = NULL)

  list(confusion_matrix = cm, metrics = metrics, roc = roc_obj)
}

#' Calibration plot for a classification model's predicted probabilities
#'
#' Discrimination (AUC) and calibration are different properties of a
#' probabilistic classifier, and a model can have excellent AUC while being
#' badly miscalibrated (e.g. systematically overconfident) — exactly what a
#' ROC curve/AUC cannot show. For any model whose predicted probability will
#' be read as a risk (a clinical risk score, a screening probability),
#' calibration matters as much as discrimination (see the TRIPOD reporting
#' guideline for clinical prediction models).
#'
#' Groups predictions into `n_bins` of (approximately) equal size by
#' predicted probability, and plots the mean predicted probability against
#' the observed event rate in each bin. A well-calibrated model's points
#' fall on the diagonal; points consistently below it indicate
#' over-confidence (predicted risk too high), consistently above indicate
#' under-confidence.
#'
#' @param predictions Data frame with `observe`, `probabilite`, as produced
#'   by [train_ml_model()].
#' @param positive_class The positive class level (must match one of
#'   `levels(predictions$observe)`).
#' @param n_bins Target number of bins (by quantile of predicted
#'   probability). Reduced automatically, with a `message()`, when there
#'   aren't enough distinct predicted probabilities to form that many bins
#'   (a small test set, or a model with few distinct outputs such as a
#'   shallow tree) — `cut()` on duplicated quantile breaks would otherwise
#'   error.
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object.
#' @export
plot_calibration <- function(predictions, positive_class, n_bins = 10,
                             palette = default_palette()) {
  obs  <- as.numeric(predictions$observe == positive_class)
  prob <- predictions$probabilite

  breaks <- unique(stats::quantile(prob, probs = seq(0, 1, length.out = n_bins + 1),
                                   na.rm = TRUE))
  if (length(breaks) < 2) {
    stop("All predicted probabilities are identical: a calibration plot needs ",
         "more than one distinct predicted value.")
  }
  if (length(breaks) - 1 < n_bins) {
    message("[plot_calibration] Only ", length(breaks) - 1, " distinct bin(s) could be ",
            "formed (", n_bins, " requested) - too few distinct predicted probabilities. ",
            "Using ", length(breaks) - 1, " bin(s) instead.")
  }

  bin <- cut(prob, breaks = breaks, include.lowest = TRUE)
  d_bin <- data.frame(bin = bin, prob = prob, obs = obs)
  agg <- stats::aggregate(cbind(prob, obs) ~ bin, data = d_bin, FUN = mean)
  names(agg) <- c("bin", "prob_moyenne", "taux_observe")
  agg$n <- as.integer(table(bin)[agg$bin])

  ggplot2::ggplot(agg, ggplot2::aes(x = prob_moyenne, y = taux_observe)) +
    ggplot2::geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = "grey50") +
    ggplot2::geom_line(colour = palette[1]) +
    ggplot2::geom_point(ggplot2::aes(size = n), colour = palette[1]) +
    ggplot2::coord_equal(xlim = c(0, 1), ylim = c(0, 1)) +
    ggplot2::labs(title = "Calibration plot",
                  subtitle = paste0("Brier score = ",
                                    round(brier_score(predictions, positive_class), 4),
                                    " | dashed line = perfect calibration"),
                  x = "Mean predicted probability (per bin)",
                  y = paste0("Observed frequency of '", positive_class, "'"), size = "n per bin")
}

#' Evaluate a regression model's predictions
#'
#' @param predictions Data frame with `observe`, `predit`, as produced by
#'   [train_ml_model()].
#'
#' @return A data frame with `RMSE`, `MAE`, `R2`, `MAPE (%)`. MAPE is `NA`
#'   when every observed value is exactly `0` (undefined: division by
#'   zero), and is otherwise computed only over the non-zero observations,
#'   with a `warning()` naming how many rows were excluded — MAPE divides by
#'   the observed value, so a single `observe == 0` (a delta or biomarker at
#'   baseline, common in biology) used to silently turn the whole metric
#'   into `Inf` instead of raising any warning.
#' @export
evaluate_regression <- function(predictions) {
  obs <- as.numeric(predictions$observe)
  pred <- as.numeric(predictions$predit)
  rmse <- sqrt(mean((obs - pred)^2))
  mae  <- mean(abs(obs - pred))
  r2   <- 1 - sum((obs - pred)^2) / sum((obs - mean(obs))^2)

  nonzero <- which(obs != 0)
  n_excluded <- length(obs) - length(nonzero)
  if (n_excluded > 0) {
    warning(n_excluded, " observation(s) with observe == 0 excluded from MAPE ",
            "(undefined: division by zero).", call. = FALSE)
  }
  mape <- if (length(nonzero) > 0) {
    mean(abs((obs[nonzero] - pred[nonzero]) / obs[nonzero]), na.rm = TRUE) * 100
  } else {
    NA_real_
  }

  data.frame(metrique = c("RMSE", "MAE", "R2", "MAPE (%)"),
             valeur = round(c(rmse, mae, r2, mape), 4))
}

#' ROC curve plot
#'
#' @param roc_obj A `pROC::roc` object, as returned in
#'   `evaluate_classification()$roc`.
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object.
#' @export
plot_roc_curve <- function(roc_obj, palette = default_palette()) {
  auc_val <- as.numeric(pROC::auc(roc_obj))
  df_roc <- data.frame(fpr = 1 - roc_obj$specificities, tpr = roc_obj$sensitivities)
  df_roc <- df_roc[order(df_roc$fpr), ]

  ggplot2::ggplot(df_roc, ggplot2::aes(fpr, tpr)) +
    ggplot2::geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = "grey50") +
    ggplot2::geom_line(colour = palette[1], linewidth = 1.3) +
    ggplot2::geom_area(fill = palette[1], alpha = .12) +
    ggplot2::annotate("text", x = .65, y = .18, label = paste0("AUC = ", round(auc_val, 3)),
                      size = 5.5, fontface = "bold", colour = palette[1]) +
    ggplot2::coord_equal() +
    ggplot2::labs(title = "ROC curve", x = "False positive rate (1 - specificity)",
                  y = "True positive rate (sensitivity)")
}

#' Confusion matrix heatmap
#'
#' @param cm A `caret::confusionMatrix` object.
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A ggplot object.
#' @export
plot_confusion_matrix <- function(cm, palette = default_palette()) {
  df_cm <- as.data.frame(cm$table)
  names(df_cm) <- c("Prediction", "Reference", "Freq")
  ggplot2::ggplot(df_cm, ggplot2::aes(Reference, Prediction, fill = Freq)) +
    ggplot2::geom_tile(colour = "white") +
    ggplot2::geom_text(ggplot2::aes(label = Freq), size = 7, fontface = "bold") +
    ggplot2::scale_fill_gradient(low = "white", high = palette[1]) +
    ggplot2::labs(title = "Confusion matrix",
                  subtitle = paste0("Accuracy = ", round(cm$overall["Accuracy"], 3)))
}

#' Observed-vs-predicted and residual plots for a regression model
#'
#' @param predictions Data frame with `observe`, `predit`.
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A list with `observed_vs_predicted` and `residuals` (ggplot
#'   objects).
#' @export
plot_regression_performance <- function(predictions, palette = default_palette()) {
  predictions$residu <- as.numeric(predictions$observe) - as.numeric(predictions$predit)

  p_obs <- ggplot2::ggplot(predictions, ggplot2::aes(x = predit, y = observe)) +
    ggplot2::geom_point(alpha = .65, colour = palette[1]) +
    ggplot2::geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = palette[2]) +
    ggplot2::labs(title = "Observed vs predicted",
                  subtitle = "The diagonal is a perfect prediction")

  p_res <- ggplot2::ggplot(predictions, ggplot2::aes(x = predit, y = residu)) +
    ggplot2::geom_point(alpha = .65, colour = palette[1]) +
    ggplot2::geom_hline(yintercept = 0, linetype = "dashed", colour = palette[2]) +
    ggplot2::geom_smooth(method = "loess", formula = y ~ x, se = FALSE, colour = palette[3]) +
    ggplot2::labs(title = "Residuals vs predicted",
                  subtitle = "Visible structure indicates model misspecification")

  list(observed_vs_predicted = p_obs, residuals = p_res)
}
