# The calibration backends are tested offline with a cheap analytic forward model
# (no simulator), so the optimiser / ensemble-smoother wiring and the manifest
# assembly are exercised without APSIM. A linear map obs = 2a + b has a known
# minimum-misfit ridge through (a, b); both backends should reach obs = target.

analytic_fm <- function(theta) {
  theta <- as.matrix(theta)
  cbind(y = 2 * theta[, 1L] + theta[, 2L])
}

test_that("obs_sd defaults to a fraction of the observation", {
  sd <- apsimR:::.apsim_obs_sd(NULL, c(y = 100))
  expect_equal(unname(sd), 10)
  expect_error(apsimR:::.apsim_obs_sd(c(-1), c(y = 1)), "positive")
})

test_that("the optim backend reaches the target and emits a parameters manifest", {
  m <- apsimR:::.apsim_calibrate_optim(
    analytic_fm, c("a", "b"), c(0, 0), c(5, 5),
    observed = c(y = 5), obs_sd = c(y = 0.2), weights = NULL, seed = 1L)
  expect_s3_class(m, "apsimR::apsim_manifest")
  expect_identical(m@inferential_target, "parameters")
  expect_lt(m@metadata$objective, 1e-4)
  fitted <- 2 * m@params[[1L]] + m@params[[2L]]
  expect_equal(fitted, 5, tolerance = 1e-2)
})

test_that("the ies backend returns a posterior ensemble matching the target", {
  skip_if_not_installed("PESTO", "0.13.0")
  m <- apsimR:::.apsim_calibrate_ies(
    analytic_fm, c("a", "b"), c(0, 0), c(5, 5),
    observed = c(y = 5), obs_sd = c(y = 0.2), n_real = 20L, noptmax = 3L,
    inflation = 0.8, seed = 1L)
  expect_s3_class(m, "apsimR::apsim_manifest")
  expect_equal(nrow(m@params), 20L)
  expect_equal(m@metadata$failure_rate, 0)
  expect_equal(m@outputs$predicted, 5, tolerance = 0.2)
})

test_that("the ies posterior has the right spread by default", {
  skip_if_not_installed("PESTO", "0.13.0")
  expect_identical(formals(apsim_calibrate)$inflation, 0)

  # y = a with a tight observation, so the posterior sd of `a` is `obs_sd`.
  m <- apsimR:::.apsim_calibrate_ies(
    function(theta) cbind(y = as.matrix(theta)[, 1L]), "a", 0, 5,
    observed = c(y = 2.5), obs_sd = c(y = 0.1), n_real = 200L, noptmax = 4L,
    inflation = formals(apsim_calibrate)$inflation, seed = 1L)
  expect_equal(stats::sd(m@params[[1L]]), 0.1, tolerance = 0.15)
})

test_that("the ies backend abstains cleanly when PESTO is absent", {
  skip_if(requireNamespace("PESTO", quietly = TRUE), "PESTO is installed")
  a <- apsim_calibrate(apsimx_fixture(), "[X].p", 0, 1,
                       observed = c(y = 1), output = "Yield", backend = "ies")
  expect_true(is_apsim_abstention(a))
  expect_identical(a$reason, "feature_unsupported")
})

# Live calibration: skipped without APSIM. Recovers a fertiliser rate from a
# target yield on a twin experiment (the simulator is its own ground truth).
test_that("optim recovers a fertiliser rate from a target yield", {
  skip_if_no_live_apsim()
  f <- apsim_example("Wheat")
  skip_if(is.na(f), "no Wheat example")
  truth <- apsim_forward_model(f, "[Fertilise at sowing].Script.Amount",
                               output = "Yield")
  skip_if(is_apsim_abstention(truth), "forward model unavailable")
  target <- truth(matrix(120, 1L, 1L))[[1L, 1L]]
  m <- apsim_calibrate(f, "[Fertilise at sowing].Script.Amount",
                       lower = 0, upper = 250, observed = c(Yield = target),
                       output = "Yield", backend = "optim", seed = 1L)
  skip_if(is_apsim_abstention(m), "calibration unavailable")
  expect_equal(m@params[[1L]], 120, tolerance = 25)
})

# apsim_calibrate() itself, with the APSIM forward model replaced by the
# analytic map above.
local_analytic_forward_model <- function(fm = analytic_fm, env = parent.frame()) {
  testthat::local_mocked_bindings(
    apsim_forward_model = function(sim, parm_paths, output, report = NULL,
                                   ...) fm,
    .env = env)
}

test_that("apsim_calibrate with optim fits the target and names the parameters", {
  local_analytic_forward_model()
  m <- apsim_calibrate(apsimx_fixture(), c("a", "b"), lower = 0, upper = 5,
                       observed = c(y = 5), output = "y", obs_sd = 0.2,
                       backend = "optim", seed = 1L)
  expect_identical(m@method, "apsim:calibrate:optim")
  expect_identical(names(m@params), c("a", "b"))
  expect_equal(2 * m@params$a + m@params$b, 5, tolerance = 1e-2)
  expect_equal(m@outputs$predicted, 5, tolerance = 1e-2)
  expect_identical(m@metadata$weights, 1 / 0.2^2)
})

test_that("explicit weights replace the default inverse variance", {
  local_analytic_forward_model()
  m <- apsim_calibrate(apsimx_fixture(), c("a", "b"), lower = 0, upper = 5,
                       observed = c(y = 5), output = "y", weights = 3,
                       backend = "optim")
  expect_identical(m@metadata$weights, 3)
})

test_that("calibration inputs are validated before any run", {
  expect_error(apsim_calibrate(apsimx_fixture(), "a", 1, 0, c(y = 1), "y"),
               "must exceed")
  expect_error(apsim_calibrate(apsimx_fixture(), "a", 0, 1, 1, "y"),
               "named numeric")
  expect_error(apsimR:::.apsim_obs_sd(c(1, 2, 3), c(y = 1, z = 2)),
               "aligned")
  expect_equal(apsimR:::.apsim_obs_sd(0.5, c(y = 1, z = 2)), c(0.5, 0.5))
})

test_that("a forward model with the wrong number of outputs is an error", {
  local_analytic_forward_model(function(theta) {
    cbind(p = 1, q = 2)
  })
  expect_error(
    apsim_calibrate(apsimx_fixture(), c("a", "b"), 0, 5,
                    observed = c(y = 5), output = "y", backend = "optim"),
    "no output named `y`.*outputs are: p, q")
})

test_that("only a single prediction can do without a name", {
  one <- apsimR:::.apsim_align_pred(matrix(1), "y")
  expect_identical(one, cbind(y = 1))
  expect_error(apsimR:::.apsim_align_pred(matrix(1:2, 1L), c("y", "z")), "names")
  expect_error(apsimR:::.apsim_align_pred(cbind(y = 1, y = 2), "y"),
               "more than one")
})

# The optimiser against a simulator that behaves as APSIM does: the output
# moves in small jumps, so a tiny step of a parameter measures the jumps and not
# the slope.
jumpy_fm <- function(calls) {
  function(theta) {
    calls$n <- calls$n + nrow(as.matrix(theta))
    x <- as.matrix(theta)[, 1L]
    cbind(y = 1000 + 24 * x + 2 * sin(1e5 * x))
  }
}

test_that("optim steps over the jumps of a simulator and finishes", {
  calls <- new.env()
  calls$n <- 0L
  local_analytic_forward_model(jumpy_fm(calls))
  m <- apsim_calibrate(apsimx_fixture(), "a", lower = 0, upper = 200,
                       observed = c(y = 1000 + 24 * 60), output = "y",
                       backend = "optim", seed = 1L)
  expect_equal(m@params$a, 60, tolerance = 0.01)
  expect_false(m@metadata$stopped_at_limit)
  expect_identical(m@metadata$n_runs, calls$n)
  expect_lt(calls$n, 100L)
})

test_that("an exact fit ends the search, and no setting is run twice", {
  seen <- new.env()
  fm <- function(theta) {
    seen$theta <- rbind(seen$theta, as.matrix(theta))
    analytic_fm(theta)
  }
  local_analytic_forward_model(fm)
  expect_no_warning(
    m <- apsim_calibrate(apsimx_fixture(), c("a", "b"), lower = 0, upper = 5,
                         observed = c(y = 5), output = "y", obs_sd = 0.2,
                         backend = "optim"))
  expect_lt(nrow(seen$theta), 60L)
  expect_identical(anyDuplicated(seen$theta), 0L)
  expect_equal(2 * m@params$a + m@params$b, 5, tolerance = 1e-4)
})

test_that("the limit on runs stops the optimiser and keeps the best run", {
  calls <- new.env()
  calls$n <- 0L
  calls$best <- Inf
  fm <- function(theta) {
    calls$n <- calls$n + 1L
    y <- (theta[[1L]] - 3)^2 + (theta[[2L]] - 1)^2 + 1
    calls$best <- min(calls$best, (y - 1)^2 / 0.01)
    cbind(y = y)
  }
  local_analytic_forward_model(fm)
  expect_warning(
    m <- apsim_calibrate(apsimx_fixture(), c("a", "b"), lower = 0, upper = 50,
                         observed = c(y = 1), output = "y", obs_sd = 0.1,
                         backend = "optim", max_runs = 12L, seed = 1L),
    "limit of 12 simulator runs")
  expect_identical(calls$n, 12L)
  expect_true(m@metadata$stopped_at_limit)
  expect_identical(m@metadata$n_runs, 12L)
  expect_identical(m@metadata$convergence, 1L)
  expect_equal(m@metadata$objective, calls$best)
})

test_that("failed runs during an optimisation are counted and reported", {
  fm <- function(theta) {
    if (theta[[1L]] > 120) {
      stop(errorCondition("every APSIM realisation failed",
                          class = "apsimR_all_runs_failed"))
    }
    cbind(y = 10 * theta[[1L]])
  }
  local_analytic_forward_model(fm)
  expect_warning(
    m <- apsim_calibrate(apsimx_fixture(), "a", lower = 0, upper = 200,
                         observed = c(y = 1190), output = "y", obs_sd = 1,
                         backend = "optim", seed = 1L),
    "APSIM runs failed")
  expect_gt(m@metadata$n_failures, 0L)
  expect_equal(m@params$a, 119, tolerance = 0.02)
})

test_that("an optimisation whose first run fails abstains", {
  local_analytic_forward_model(function(theta) cbind(y = NA_real_))
  ab <- apsim_calibrate(apsimx_fixture(), "a", lower = 0, upper = 1,
                        observed = c(y = 1), output = "y", backend = "optim")
  expect_true(is_apsim_abstention(ab))
  expect_identical(ab$reason, "run_failed")
  expect_match(ab$detail, "centre of the box")
})

test_that("the limit on runs is checked", {
  for (bad in list(0, -1, 2.5, NA, c(5, 6), "a")) {
    expect_error(apsim_calibrate(apsimx_fixture(), "a", 0, 1, c(y = 1), "y",
                                 backend = "optim", max_runs = bad),
                 "`max_runs`")
  }
})

test_that("the ensemble smoother reports its failed runs, and abstains on many", {
  skip_if_not_installed("PESTO", "0.13.0")
  flaky <- function(cut) {
    function(theta) {
      out <- analytic_fm(theta)
      out[theta[, 1L] > cut, ] <- NA_real_
      out
    }
  }
  run <- function(cut) {
    local_analytic_forward_model(flaky(cut))
    apsim_calibrate(apsimx_fixture(), c("a", "b"), lower = 0, upper = 5,
                    observed = c(y = 5), output = "y", obs_sd = 0.2,
                    backend = "ies", n_real = 40L, noptmax = 2L, seed = 1L)
  }
  expect_warning(m <- run(4.8), "parameter sets failed")
  expect_gt(m@metadata$failure_rate, 0)
  ab <- run(2)
  expect_true(is_apsim_abstention(ab))
  expect_match(ab$detail, "`max_fail_frac`")
})

test_that("optim follows a curved valley to its end and reports that it finished", {
  # a Rosenbrock valley; the output is zero at a = b = 1
  valley <- function(theta) {
    cbind(y = theta[[1L]] - 1, z = 10 * (theta[[2L]] - theta[[1L]]^2))
  }
  local_analytic_forward_model(valley)
  m <- apsim_calibrate(apsimx_fixture(), c("a", "b"), lower = c(-2, -1),
                       upper = c(2, 3), observed = c(y = 0, z = 0),
                       output = c("y", "z"), obs_sd = 1, backend = "optim",
                       max_runs = 400L)
  expect_lt(m@metadata$objective, 1e-3)
  expect_identical(m@metadata$convergence, 0L)
})

test_that("an ensemble returns only the parameter sets that ran", {
  skip_if_not_installed("PESTO", "0.13.0")
  fm <- function(theta) {
    out <- cbind(y = 2 * theta[, 1L] + theta[, 2L])
    out[theta[, 1L] > 0.7, ] <- NA_real_
    attr(out, "failures") <- rep("too warm", sum(theta[, 1L] > 0.7))
    out
  }
  local_analytic_forward_model(fm)
  expect_warning(
    m <- apsim_calibrate(apsimx_fixture(), c("a", "b"), lower = 0, upper = 1,
                         observed = c(y = 1), output = "y", obs_sd = 0.1,
                         backend = "ies", n_real = 20L, noptmax = 2L,
                         max_fail_frac = 0.6, seed = 1L),
    "First failure: too warm")
  expect_true(all(m@params$a <= 0.7))
  expect_true(all(is.finite(m@metadata$obs_ensemble$y)))
  expect_identical(m@metadata$n_real, nrow(m@params))
  expect_identical(nrow(m@params) + nrow(m@metadata$failed), 20L)
  expect_true(all(m@metadata$failed$a > 0.7))
  expect_equal(m@metadata$posterior_mean, colMeans(m@params))
  expect_s3_class(as_pesto_manifest(m), "PESTO::pesto_ensemble_manifest")
})

test_that("the failure limit counts parameter sets, however often each one ran", {
  skip_if_not_installed("PESTO", "0.13.0")
  local_analytic_forward_model(function(theta) {
    out <- cbind(y = 2 * theta[, 1L] + theta[, 2L])
    out[theta[, 1L] > 0.7, ] <- NA_real_
    out
  })
  run <- function(limit) {
    apsim_calibrate(apsimx_fixture(), c("a", "b"), lower = 0, upper = 1,
                    observed = c(y = 1), output = "y", obs_sd = 0.1,
                    backend = "ies", n_real = 40L, noptmax = 4L,
                    max_fail_frac = limit, seed = 1L)
  }
  # 12 of the 40 sets fail
  ab <- run(0.29)
  expect_true(is_apsim_abstention(ab))
  expect_match(ab$detail, "12 of 40 parameter sets failed")
  w <- testthat::capture_warnings(m <- run(0.31))
  expect_length(w, 1L)
  expect_match(w, "12 of 40 parameter sets failed; 28 are returned")
  prior <- apsim_design(c("a", "b"), 0, 1, n = 40L, method = "lhs", seed = 1L)
  hot <- as.data.frame(prior[prior[, "a"] > 0.7, ])
  expect_equal(m@metadata$failed[order(m@metadata$failed$a), ],
               hot[order(hot$a), ], ignore_attr = TRUE)
})

test_that("an ensemble whose runs all fail at the last step abstains", {
  skip_if_not_installed("PESTO", "0.13.0")
  calls <- 0L
  local_analytic_forward_model(function(theta) {
    calls <<- calls + 1L
    # two iterations make two calls, and the third is the final run
    if (calls > 2L) {
      stop(errorCondition("every APSIM realisation failed",
                          class = "apsimR_all_runs_failed"))
    }
    cbind(y = 2 * theta[, 1L] + theta[, 2L])
  })
  ab <- apsim_calibrate(apsimx_fixture(), c("a", "b"), lower = 0, upper = 1,
                        observed = c(y = 1), output = "y", obs_sd = 0.1,
                        backend = "ies", n_real = 20L, noptmax = 2L, seed = 1L)
  expect_true(is_apsim_abstention(ab))
  expect_match(ab$detail, "20 of 20 parameter sets failed")
})

test_that("an ensemble that PESTO gives up on abstains", {
  skip_if_not_installed("PESTO", "0.13.0")
  for (cut in c(-1, 0.1)) {
    local_analytic_forward_model(function(theta) {
      out <- cbind(y = theta[, 1L] + theta[, 2L])
      out[theta[, 1L] > cut, ] <- NA_real_
      out
    })
    ab <- apsim_calibrate(apsimx_fixture(), c("a", "b"), lower = 0, upper = 1,
                          observed = c(y = 1), output = "y", obs_sd = 0.1,
                          backend = "ies", n_real = 10L, noptmax = 2L,
                          seed = 1L)
    expect_true(is_apsim_abstention(ab))
    expect_identical(ab$reason, "run_failed")
  }
})
