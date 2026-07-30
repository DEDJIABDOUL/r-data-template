# ==============================================================================
# R/machine_learning.R
# ------------------------------------------------------------------------------
# Modular predictive modelling via caret, extracted from section 18 of
# templates/analyse_donnees_template.R.
#
# METHODOLOGICAL RULES THAT MUST NEVER BE BROKEN (kept from the template):
#   1. The TEST set is used exactly once, at the very end.
#   2. Preprocessing (centering, scaling, imputation) is learned on TRAIN and
#      applied to TEST -> otherwise data leakage and inflated performance.
#   3. The split must be STRATIFIED on the outcome
#      (caret::createDataPartition does this by default).
#   4. Feature selection happens INSIDE cross-validation, never before it.
# ==============================================================================

#' Map a friendly method name to its caret algorithm
#'
#' @return A named list; each element has `method` (caret method string),
#'   `family` (glm family, if applicable) and `pkg` (extra package
#'   required, if any).
#' @export
ml_method_map <- function() {
  list(
    logistic      = list(method = "glm",       family = "binomial", pkg = NULL),
    linear        = list(method = "lm",        family = NULL,       pkg = NULL),
    random_forest = list(method = "rf",        family = NULL,       pkg = "randomForest"),
    svm           = list(method = "svmRadial", family = NULL,       pkg = "kernlab"),
    knn           = list(method = "knn",       family = NULL,       pkg = NULL),
    xgboost       = list(method = "xgbTree",   family = NULL,       pkg = "xgboost")
  )
}

#' Train a predictive model with a stratified train/test split and
#' cross-validation
#'
#' @param df A complete-case data frame (rows with `NA` should be removed
#'   beforehand, e.g. with `stats::complete.cases()`).
#' @param target_var Name of the outcome column.
#' @param problem_type `"classification"` or `"regression"`.
#' @param method One of the names returned by [ml_method_map()] (default
#'   `"logistic"`).
#' @param train_ratio Proportion of rows used for training.
#' @param cv_folds,cv_repeats Cross-validation folds/repeats.
#' @param class_threshold Decision threshold for classification (default
#'   `0.5`); lower it to favour sensitivity (e.g. in screening contexts).
#' @param positive_class The outcome level to treat as "positive" (the
#'   disease/event/failure class whose probability is thresholded and whose
#'   sensitivity/specificity/ROC direction is reported) — one of the
#'   original levels of `df[[target_var]]`, *before* `make.names()`
#'   sanitisation. **Always set this explicitly for a real analysis**: if
#'   left `NULL`, it defaults to the second level of `target_var` in
#'   whatever order R already assigned to it (typically alphabetical), which
#'   silently picks the wrong class for labels such as `"Alive"`/`"Dead"`
#'   (`"Alive"` sorts first) and inverts every classification metric without
#'   raising an error. A one-time `message()` is printed when the default is
#'   used, naming the class it picked.
#' @param seed Random seed for the split and the model fit.
#'
#' @return A list with `model` (the `caret::train` object, or `NULL` on
#'   failure), `train_set`, `test_set`, `predictions` (data frame with
#'   `observe`, `predit`, and `probabilite` for classification), and
#'   `positive_class` (classification only; the resolved, `make.names()`-
#'   sanitised level actually used).
#' @export
train_ml_model <- function(df, target_var, problem_type = "classification",
                           method = "logistic", train_ratio = 0.80,
                           cv_folds = 5, cv_repeats = 1, class_threshold = 0.5,
                           positive_class = NULL, seed = 123) {
  if (!has_pkg("caret")) stop("Package 'caret' is required for train_ml_model().")

  ml_data <- df
  y_ml <- ml_data[[target_var]]

  if (problem_type == "classification") {
    if (!is.factor(y_ml)) y_ml <- as.factor(y_ml)
    lvls_original <- levels(y_ml)

    if (!is.null(positive_class)) {
      if (!positive_class %in% lvls_original) {
        stop("positive_class = '", positive_class, "' is not a level of '", target_var,
             "' (levels: ", paste(lvls_original, collapse = ", "), ")")
      }
    } else {
      positive_class <- lvls_original[2]
      message("[train_ml_model] positive_class not specified: defaulting to '",
              positive_class, "' (2nd level of '", target_var, "'; levels are ",
              paste(lvls_original, collapse = ", "), "). This determines the direction of ",
              "sensitivity/specificity and the ROC curve - pass positive_class explicitly ",
              "(the disease/event/failure class) rather than relying on this default.")
    }

    levels(y_ml) <- make.names(lvls_original)
    positive_class <- make.names(lvls_original)[lvls_original == positive_class]
    ml_data[[target_var]] <- y_ml
  }

  set.seed(seed)
  idx_train <- caret::createDataPartition(ml_data[[target_var]], p = train_ratio, list = FALSE)
  train_set <- ml_data[idx_train, , drop = FALSE]
  test_set  <- ml_data[-idx_train, , drop = FALSE]

  ctrl <- caret::trainControl(
    method          = if (cv_repeats > 1) "repeatedcv" else "cv",
    number          = cv_folds, repeats = cv_repeats,
    classProbs      = (problem_type == "classification"),
    summaryFunction = if (problem_type == "classification") {
      caret::twoClassSummary
    } else {
      caret::defaultSummary
    },
    savePredictions = "final", verboseIter = FALSE
  )

  spec <- ml_method_map()[[method]]
  if (is.null(spec)) stop("Unrecognised ML method: ", method)
  if (!is.null(spec$pkg)) ensure_packages(spec$pkg, load = FALSE)

  metrique   <- if (problem_type == "classification") "ROC" else "RMSE"
  formule_ml <- stats::as.formula(paste(target_var, "~ ."))

  set.seed(seed)
  model <- tryCatch({
    args <- list(formule_ml, data = train_set, method = spec$method, trControl = ctrl,
                 metric = metrique, preProcess = c("center", "scale", "nzv"), tuneLength = 5)
    if (!is.null(spec$family)) args$family <- spec$family
    do.call(caret::train, args)
  }, error = function(e) {
    warning("Training failed: ", e$message)
    NULL
  })

  predictions <- NULL
  if (!is.null(model)) {
    if (problem_type == "classification") {
      pred_prob  <- stats::predict(model, newdata = test_set, type = "prob")
      pred_class <- factor(
        ifelse(pred_prob[[positive_class]] > class_threshold, positive_class,
               setdiff(levels(y_ml), positive_class)),
        levels = levels(y_ml))
      predictions <- data.frame(observe = test_set[[target_var]], predit = pred_class,
                                probabilite = pred_prob[[positive_class]])
    } else {
      pred_val <- stats::predict(model, newdata = test_set)
      predictions <- data.frame(observe = test_set[[target_var]], predit = pred_val)
    }
  }

  list(model = model, train_set = train_set, test_set = test_set,
       predictions = predictions, positive_class = positive_class)
}

#' Variable importance table and plot for a trained caret model
#'
#' @param model A `caret::train` object.
#' @param top_n Number of top variables to keep.
#' @param palette Colour vector, see [default_palette()].
#'
#' @return A list with `table` (data frame) and `plot` (ggplot object), or
#'   `NULL` if importance could not be computed.
#' @export
plot_variable_importance <- function(model, top_n = 20, palette = default_palette()) {
  imp <- tryCatch(caret::varImp(model), error = function(e) NULL)
  if (is.null(imp)) return(NULL)

  df_imp <- imp$importance
  df_imp$variable <- rownames(df_imp)
  names(df_imp)[1] <- "importance"
  df_imp <- utils::head(df_imp[order(-df_imp$importance), ], top_n)

  p <- ggplot2::ggplot(df_imp,
                       ggplot2::aes(x = importance, y = stats::reorder(variable, importance))) +
    ggplot2::geom_col(fill = palette[1]) +
    ggplot2::labs(title = "Variable importance", x = "Relative importance", y = NULL)

  list(table = df_imp, plot = p)
}
