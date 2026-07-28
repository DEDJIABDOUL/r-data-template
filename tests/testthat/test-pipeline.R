test_that("run_step executes, checkpoints to disk, and skips recomputation on a hit", {
  ck <- tempfile("ck_")
  calls <- 0
  make_val <- function() { calls <<- calls + 1; 42 }

  v1 <- run_step("step1", make_val(), checkpoint_dir = ck)
  expect_equal(v1, 42)
  expect_equal(calls, 1)
  expect_true(file.exists(file.path(ck, "step1.rds")))

  v2 <- run_step("step1", make_val(), checkpoint_dir = ck)   # cache hit: not recomputed
  expect_equal(v2, 42)
  expect_equal(calls, 1)

  v3 <- run_step("step1", make_val(), checkpoint_dir = ck, overwrite = TRUE)
  expect_equal(v3, 42)
  expect_equal(calls, 2)                                     # forced recompute

  unlink(ck, recursive = TRUE)
})

test_that("run_step without checkpoint_dir always recomputes", {
  calls <- 0
  make_val <- function() { calls <<- calls + 1; calls }

  expect_equal(run_step("no_ck", make_val()), 1)
  expect_equal(run_step("no_ck", make_val()), 2)
})

test_that("run_step isolates a failure, returns NULL, and lets later steps run", {
  pipeline_status(reset = TRUE)

  result <- run_step("will_fail", stop("boom"))
  expect_null(result)

  after <- run_step("after_failure", 99)
  expect_equal(after, 99)

  st <- pipeline_status()
  expect_equal(st$status[st$step == "will_fail"], "failed")
  expect_true(grepl("boom", st$message[st$step == "will_fail"]))
  expect_equal(st$status[st$step == "after_failure"], "ok")
})

test_that("pipeline_status(reset = TRUE) clears the recorded history", {
  pipeline_status(reset = TRUE)
  run_step("x", 1)
  expect_equal(nrow(pipeline_status()), 1)
  pipeline_status(reset = TRUE)
  expect_equal(nrow(pipeline_status()), 0)
})
