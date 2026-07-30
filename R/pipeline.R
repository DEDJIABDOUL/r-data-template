# ==============================================================================
# R/pipeline.R
# ------------------------------------------------------------------------------
# Error isolation and on-disk checkpointing for a sequential analysis script
# (templates/analyse_donnees_template.R, or any script built on R/).
#
# PROBLEM THIS SOLVES: a plain sequential R script stops entirely the moment
# one section raises an error - a typo in section 18 (machine learning)
# throws away the completed sections 05-17 and forces a full re-run. run_step()
# wraps each stage so a failure is isolated (logged, reported, execution
# continues) and, when checkpointing is enabled, a successful stage is never
# recomputed on a subsequent run unless explicitly asked to.
#
# For projects that outgrow this lightweight approach - many interdependent
# stages, need for a dependency graph, parallel execution of independent
# branches - see docs/pipeline_resilience.md for the equivalent design using
# the 'targets' package, which formalises the same idea (skip what already
# succeeded and is unchanged) with a proper dependency graph instead of a
# flat sequence of named steps.
# ==============================================================================

.pipeline_env <- new.env(parent = emptyenv())
.pipeline_env$log <- data.frame(
  step = character(0), status = character(0),
  message = character(0), horodatage = character(0),
  stringsAsFactors = FALSE
)

.pipeline_record <- function(step, status, message = NA_character_) {
  .pipeline_env$log <- rbind(
    .pipeline_env$log,
    data.frame(step = step, status = status, message = message,
               horodatage = format(Sys.time(), "%H:%M:%S"),
               stringsAsFactors = FALSE)
  )
  invisible(NULL)
}

#' Run one pipeline step with error isolation and on-disk checkpointing
#'
#' Wraps a single pipeline stage (e.g. "import", "cleaning", "PCA") so that a
#' failure logs the error and lets the *rest of the script* keep running,
#' instead of stopping everything (the default behaviour of a plain
#' sequential R script - see the file header of `R/pipeline.R`). When
#' `checkpoint_dir` is given and a checkpoint for `name` already exists, the
#' step is skipped and the cached result is reloaded instead of being
#' recomputed - useful when re-running a long script after fixing a later
#' section.
#'
#' @param name Unique step name (used as the checkpoint file name and in the
#'   status log returned by [pipeline_status()]).
#' @param expr An expression producing the value this step returns (a data
#'   frame, a model, a list of results...). Wrap multi-statement code in
#'   `{ }`; only the value of the last statement is checkpointed/returned,
#'   exactly as with a bare `{ }` block.
#' @param checkpoint_dir Directory where per-step `.rds` checkpoints are
#'   written/read. `NULL` (default) disables checkpointing: the step always
#'   re-runs, but errors are still isolated and logged.
#' @param overwrite Force recomputation even if a checkpoint exists.
#' @param log_file Optional log file forwarded to [log_msg()].
#'
#' @return The value of `expr` (freshly computed or reloaded from the
#'   checkpoint), or `NULL` if the step raised an error. A step that
#'   legitimately returns `NULL` is indistinguishable from a failed one and
#'   is never checkpointed — return an explicit sentinel (e.g.
#'   `list(ok = TRUE, value = NULL)`) if that case matters for a given step.
#'   Call [pipeline_status()] to see which is which.
#' @export
#'
#' @examples
#' ck <- tempfile("checkpoints_")
#' x <- run_step("simulate", simulate_dataset(n = 20, seed = 1), checkpoint_dir = ck)
#' y <- run_step("will_fail", stop("boom"), checkpoint_dir = ck)
#' pipeline_status()
#' unlink(ck, recursive = TRUE)
run_step <- function(name, expr, checkpoint_dir = NULL, overwrite = FALSE,
                     log_file = NULL) {
  ck_file <- if (!is.null(checkpoint_dir)) file.path(checkpoint_dir, paste0(name, ".rds")) else NULL

  if (!is.null(ck_file) && file.exists(ck_file) && !isTRUE(overwrite)) {
    log_msg("[", name, "] loaded from checkpoint (skipped)", log_file = log_file)
    .pipeline_record(name, "skipped_cached")
    return(readRDS(ck_file))
  }

  log_msg("[", name, "] running...", log_file = log_file)
  result <- tryCatch({
    val <- expr
    log_msg("[", name, "] OK", log_file = log_file)
    .pipeline_record(name, "ok")
    val
  }, error = function(e) {
    log_msg("[", name, "] FAILED: ", conditionMessage(e), log_file = log_file)
    warning("Step '", name, "' failed: ", conditionMessage(e), call. = FALSE)
    .pipeline_record(name, "failed", conditionMessage(e))
    NULL
  })

  if (!is.null(ck_file) && !is.null(result)) {
    dir.create(dirname(ck_file), recursive = TRUE, showWarnings = FALSE)
    saveRDS(result, ck_file)
  }
  result
}

#' Status report of every [run_step()] call made so far in this R session
#'
#' @param reset Clear the recorded history after returning it.
#'
#' @return A data frame: `step`, `status` (`"ok"`, `"failed"`,
#'   `"skipped_cached"`), `message` (error message when `status == "failed"`,
#'   `NA` otherwise), `horodatage`.
#' @export
pipeline_status <- function(reset = FALSE) {
  out <- .pipeline_env$log
  if (isTRUE(reset)) .pipeline_env$log <- .pipeline_env$log[0, ]
  out
}
