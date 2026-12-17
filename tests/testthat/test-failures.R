# What the verbs do when some simulator runs fail: leave the runs out, say how
# many, record which settings, and abstain above the accepted share.

linear2 <- function(theta) {
  theta <- as.matrix(theta)
  cbind(Yield = 2 * theta[, 1L] + theta[, 2L])
}

# `fm` with the rows in `rows` of each call turned into failed runs.
failing_rows <- function(fm, rows) {
  function(theta) {
    out <- fm(theta)
    out[rows[rows <= nrow(out)], ] <- NA_real_
    out
  }
}

local_forward_model <- function(fm, env = parent.frame()) {
  testthat::local_mocked_bindings(
    apsim_forward_model = function(sim, parm_paths, output, report = NULL,
                                   ...) fm,
    .env = env)
}

test_that("Morris effects stay exact when a run fails, and the loss is said", {
  # Effects of 2a + b over [0, 5] are 10 and 5 with no spread. A failed run
  # filled with the average would bend both and give them a spread.
  local_forward_model(failing_rows(linear2, 1L))
  expect_warning(
    m <- apsim_sensitivity(apsimx_fixture(), c("a", "b"), lower = 0, upper = 5,
                           output = "Yield", method = "morris", morris_r = 10L,
                           seed = 1L),
    "1 of 30 APSIM runs failed")
  expect_equal(m@params$mu_star, c(10, 5))
  expect_equal(m@params$sigma, c(0, 0))
  expect_identical(m@metadata$n_failures, 1L)
  expect_identical(m@metadata$n_runs, 30L)
  expect_identical(m@metadata$n_trajectories, 9L)
  expect_s3_class(m@metadata$failed, "data.frame")
  expect_identical(names(m@metadata$failed), c("a", "b"))
  expect_identical(nrow(m@metadata$failed), 1L)
})

test_that("Sobol indices use only the complete rows of the design", {
  # Two base rows lose one run each. The indices must be those of Jansen's
  # formulae on the remaining rows, worked out here without the package.
  seen <- new.env()
  fm <- function(theta) {
    seen$x <- as.matrix(theta)
    failing_rows(linear2, c(3L, 64L))(theta)  # base rows 3 and 4 (n = 60)
  }
  local_forward_model(fm)
  expect_warning(
    m <- apsim_sensitivity(apsimx_fixture(), c("a", "b"), lower = 0, upper = 5,
                           output = "Yield", method = "sobol", sobol_n = 60L,
                           nboot = 0L, seed = 2L),
    "2 of 240 APSIM runs failed")
  y <- matrix(linear2(seen$x)[, 1L], nrow = 60L)[-(3:4), ]
  v <- stats::var(y[, 1L])
  # the package divides the sums of squares by 2 n - 1
  first <- 1 - colSums((y[, 2L] - y[, 3:4])^2) / (2 * nrow(y) - 1) / v
  total <- colSums((y[, 1L] - y[, 3:4])^2) / (2 * nrow(y) - 1) / v
  expect_equal(m@params$S, first, ignore_attr = TRUE)
  expect_equal(m@params$T, total, ignore_attr = TRUE)
  expect_identical(m@metadata$n_base, 58L)
})

test_that("sensitivity abstains above the accepted share, and before Sobol", {
  calls <- 0L
  fm <- function(theta) {
    calls <<- calls + 1L
    failing_rows(linear2, 1:4)(theta)
  }
  local_forward_model(fm)
  ab <- apsim_sensitivity(apsimx_fixture(), c("a", "b"), lower = 0, upper = 5,
                          output = "Yield", method = "both", morris_r = 10L,
                          sobol_n = 50L, nboot = 0L, seed = 1L)
  expect_true(is_apsim_abstention(ab))
  expect_identical(ab$reason, "run_failed")
  expect_match(ab$detail, "4 of 30 APSIM runs failed")
  expect_match(ab$detail, "10%")
  expect_identical(calls, 1L)
})

test_that("a higher accepted share lets the analysis go on, with a warning", {
  local_forward_model(failing_rows(linear2, 1:4))
  expect_warning(
    m <- apsim_sensitivity(apsimx_fixture(), c("a", "b"), lower = 0, upper = 5,
                           output = "Yield", morris_r = 10L,
                           max_fail_frac = 0.2, seed = 1L),
    "4 of 30")
  expect_identical(m@metadata$n_trajectories, 8L)
  expect_equal(m@params$mu_star, c(10, 5))
})

test_that("too few complete trajectories abstain, whatever the accepted share", {
  local_forward_model(failing_rows(linear2, c(1L, 4L, 7L)))
  ab <- apsim_sensitivity(apsimx_fixture(), c("a", "b"), lower = 0, upper = 5,
                          output = "Yield", morris_r = 4L, max_fail_frac = 1,
                          seed = 1L)
  expect_true(is_apsim_abstention(ab))
  expect_match(ab$detail, "only 1 of 4 trajectories")
})

test_that("a design without failures gives no warning", {
  local_forward_model(linear2)
  expect_no_warning(
    m <- apsim_sensitivity(apsimx_fixture(), c("a", "b"), lower = 0, upper = 5,
                           output = "Yield", method = "both", morris_r = 4L,
                           sobol_n = 50L, nboot = 0L, seed = 1L))
  expect_identical(m@metadata$n_failures, 0L)
  expect_identical(nrow(m@metadata$failed), 0L)
})

test_that("an emulator says which design runs it lost", {
  fm <- function(theta) {
    y <- sin(as.matrix(theta)[, 1L])
    y[1L] <- NA_real_
    cbind(Yield = y)
  }
  local_forward_model(fm)
  expect_warning(
    em <- apsim_emulate(apsimx_fixture(), "x", lower = 0, upper = 10,
                        output = "Yield", n = 12L, design = "grid", seed = 1L),
    "1 of 12 APSIM runs failed")
  expect_length(em@y, 11L)
  expect_identical(nrow(em@failed), 1L)
  expect_identical(names(em@failed), "x")
  expect_output(print(em), "failed:  1 of 12")
  ab <- apsim_emulate(apsimx_fixture(), "x", lower = 0, upper = 10,
                      output = "Yield", n = 12L, design = "grid",
                      max_fail_frac = 0.05, seed = 1L)
  expect_true(is_apsim_abstention(ab))
  expect_match(ab$detail, "1 of 12 APSIM runs failed")
})

test_that("a ground truth says which units it lost", {
  osse <- function(theta) {
    theta <- as.matrix(theta)
    y <- theta[, 1L] + 2 * theta[, 2L]
    y[21L] <- NA_real_                     # the treated run of unit 1 of 20
    cbind(Y = y)
  }
  local_forward_model(osse)
  units <- data.frame(x = seq_len(20L))
  expect_warning(
    gr <- apsim_ground_truth(apsimx_fixture(), "T", control = 0, treated = 10,
                             units = units, output = "Y", seed = 1L),
    "1 of 20 units failed")
  expect_identical(nrow(gr@observed), 19L)
  expect_identical(gr@failed$x, 1L)
  expect_output(print(gr), "failed:     1 of 20")
  ab <- apsim_ground_truth(apsimx_fixture(), "T", control = 0, treated = 10,
                           units = units, output = "Y", max_fail_frac = 0.01,
                           seed = 1L)
  expect_true(is_apsim_abstention(ab))
  expect_match(ab$detail, "1 of 20 units failed")
})

test_that("the accepted share is checked before any run", {
  for (bad in list(-0.1, 1.1, NA_real_, c(0.1, 0.2), "a")) {
    expect_error(
      apsim_sensitivity(apsimx_fixture(), "a", lower = 0, upper = 1,
                        output = "Yield", max_fail_frac = bad),
      "between 0 and 1")
  }
})

test_that("the simulator's message is found above its stack trace", {
  out <- c("----", "ERROR in file: a.apsimx", "Simulation name: Simulation",
           "Models.Core.SimulationException",
           " ---> Models.Core.ApsimXException: Cannot find weather file 'x.met'",
           "   at Models.Climate.Weather.GetMetData(DateTime date)",
           "   at APSIM.Shared.JobRunning.JobRunner.Run(IRunnable job)",
           "ERRORS FOUND!!")
  expect_identical(apsimR:::.apsim_failure_detail(out),
                   "Cannot find weather file 'x.met'")
  expect_identical(apsimR:::.apsim_failure_detail(c("Loading", "", "stopped")),
                   "Loading | stopped")
})

test_that("failed forward runs are missing rows that carry the reason", {
  on.exit(apsim_configure(), add = TRUE)
  local_fake_simulator(apply = function(cfg, work) {
    value <- as.numeric(sub(".*= ", "", readLines(cfg)[[1L]]))
    if (value > 100) {
      return(failed_run(" ---> Models.Core.ApsimXException: Rate too high",
                        "   at Models.Run()", "ERRORS FOUND!!"))
    }
    write_datastore(db_path(work), list(Report = data.frame(Yield = value)))
    "Finished"
  })
  fm <- apsim_forward_model(apsimx_fixture(), "N", output = "Yield")
  obs <- fm(matrix(c(50, 150, 80), ncol = 1L))
  expect_identical(unname(obs[, 1L]), c(50, NA, 80))
  expect_identical(attr(obs, "failures"), "Rate too high")
  expect_null(attr(fm(matrix(c(50, 80), ncol = 1L)), "failures"))
  expect_error(fm(matrix(150, 1L, 1L)), "Rate too high")
  expect_warning(
    em <- apsim_emulate(apsimx_fixture(), "N", lower = 0, upper = 105,
                        output = "Yield", n = 22L, design = "grid", seed = 1L),
    "First failure: Rate too high")
})
