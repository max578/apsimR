# The emulator's GP, leave-one-out diagnostics and prediction are tested offline
# on a known smooth function; only the design-running step needs the simulator.

smooth_truth <- function(X) {
  X <- as.matrix(X)
  sin(X[, 1L]) + 0.1 * X[, 1L]
}

test_that("the exact GP interpolates the training data and predicts the truth", {
  X <- matrix(seq(0, 10, length.out = 15L), ncol = 1L)
  y <- smooth_truth(X)
  gp <- apsimR:::.apsim_gp_train(X, y)
  at_train <- apsimR:::.apsim_gp_predict(gp, X)
  expect_equal(at_train$mean, y, tolerance = 1e-3)        # interpolation
  q <- matrix(c(2.5, 7.3), ncol = 1L)
  pred <- apsimR:::.apsim_gp_predict(gp, q)
  expect_equal(pred$mean, smooth_truth(q), tolerance = 1e-2)
  expect_true(all(pred$sd >= 0))
})

test_that("the exact GP fits ARD hyperparameters, not a fixed length-scale", {
  # Anisotropic target: input 1 drives the response, input 2 is near-inert. A
  # genuine ML-fitted ARD GP must give the active input a SHORTER length-scale
  # than the inert one (the fixed-median-heuristic predecessor could not, which
  # is what made its "exact" label false on anisotropic functions like Branin).
  set.seed(20260623)
  x <- cbind(stats::runif(40L, 0, 3), stats::runif(40L, 0, 3))
  y <- sin(3 * x[, 1L]) + 0.02 * x[, 2L]
  gp <- apsimR:::.apsim_gp_train(x, y)
  expect_length(gp$ell, 2L)
  expect_lt(gp$ell[[1L]], gp$ell[[2L]])           # active dim earns a tighter scale
  at_train <- apsimR:::.apsim_gp_predict(gp, x)
  expect_equal(at_train$mean, y, tolerance = 1e-2)  # near-interpolation
  loo <- apsimR:::.apsim_emulator_loo(
    apsimR:::.apsim_emulator_backend("exact"), x, y)
  expect_gt(loo$r2, 0.9)                            # out-of-sample skill
})

test_that("leave-one-out diagnostics are accurate on a smooth function", {
  X <- matrix(seq(0, 10, length.out = 20L), ncol = 1L)
  y <- smooth_truth(X)
  loo <- apsimR:::.apsim_emulator_loo(
    apsimR:::.apsim_emulator_backend("exact"), X, y)
  expect_lt(loo$rmse, 0.05)
  expect_gt(loo$r2, 0.99)
  expect_length(loo$predicted, 20L)
})

test_that("predict() dispatches on the S7 emulator object", {
  X <- matrix(seq(0, 10, length.out = 12L), ncol = 1L)
  y <- smooth_truth(X)
  impl <- apsimR:::.apsim_emulator_backend("exact")
  em <- apsimR:::apsim_emulator(
    backend = "exact", parm_paths = "x", target = "y", X = X,
    y = as.numeric(y), gp = impl$train(X, y),
    loo = apsimR:::.apsim_emulator_loo(impl, X, y))
  out <- predict(em, matrix(c(2.5, 7.3), ncol = 1L))
  expect_s3_class(out, "data.frame")
  expect_identical(names(out), c("mean", "sd"))
  expect_equal(out$mean, smooth_truth(matrix(c(2.5, 7.3), ncol = 1L)),
               tolerance = 1e-2)
})

test_that("the pesto backend abstains when PESTO is absent", {
  skip_if(requireNamespace("PESTO", quietly = TRUE), "PESTO is installed")
  a <- apsim_emulate(apsimx_fixture(), "[X].p", 0, 1, output = "Yield",
                     backend = "pesto")
  expect_true(is_apsim_abstention(a))
  expect_identical(a$reason, "feature_unsupported")
})

# Live emulation: skipped without APSIM. A fertiliser->yield emulator should fit.
test_that("an APSIM yield emulator fits with good LOO accuracy", {
  skip_if_no_live_apsim()
  f <- apsim_example("Wheat")
  skip_if(is.na(f), "no Wheat example")
  em <- apsim_emulate(f, "[Fertilise at sowing].Script.Amount",
                      lower = 0, upper = 250, output = "Yield", n = 10L,
                      seed = 1L)
  skip_if(is_apsim_abstention(em), "emulation unavailable")
  expect_s3_class(em, "apsimR::apsim_emulator", exact = FALSE)
  expect_true(is.finite(em@loo$rmse))
})

# apsim_emulate() itself, with the APSIM forward model replaced by the smooth
# function above.
local_smooth_forward_model <- function(fm, env = parent.frame()) {
  testthat::local_mocked_bindings(
    apsim_forward_model = function(sim, parm_paths, output, report = NULL,
                                   ...) fm,
    .env = env)
}

test_that("apsim_emulate fits a surrogate that predicts the function", {
  local_smooth_forward_model(function(theta) cbind(Yield = smooth_truth(theta)))
  em <- apsim_emulate(apsimx_fixture(), "x", lower = 0, upper = 10,
                      output = "Yield", n = 15L, design = "grid", seed = 1L)
  expect_s3_class(em, "apsimR::apsim_emulator", exact = FALSE)
  expect_identical(em@target, "Yield")
  expect_length(em@y, 15L)
  q <- matrix(c(2.5, 7.3), ncol = 1L)
  expect_equal(predict(em, q)$mean, smooth_truth(q), tolerance = 0.05)
  expect_output(print(em), "design:  15 points")
})

test_that("design runs that fail are dropped before fitting", {
  local_smooth_forward_model(function(theta) {
    y <- smooth_truth(theta)
    y[1L] <- NA_real_
    cbind(Yield = y)
  })
  expect_warning(
    em <- apsim_emulate(apsimx_fixture(), "x", lower = 0, upper = 10,
                        output = "Yield", n = 12L, design = "grid", seed = 1L),
    "1 of 12 APSIM runs failed")
  expect_length(em@y, 11L)
})

test_that("too few finite design runs abstain instead of fitting", {
  local_smooth_forward_model(function(theta) {
    y <- rep(NA_real_, nrow(as.matrix(theta)))
    y[1:2] <- 1
    cbind(Yield = y)
  })
  ab <- apsim_emulate(apsimx_fixture(), "x", lower = 0, upper = 10,
                      output = "Yield", n = 10L, seed = 1L)
  expect_true(is_apsim_abstention(ab))
  expect_identical(ab$reason, "run_failed")
  expect_match(ab$detail, "only 2 of 10")
})

test_that("an unknown backend name is an error", {
  expect_error(apsimR:::.apsim_emulator_backend("kriging"),
               "unknown emulator backend")
})
