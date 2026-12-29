# Awkward but legal inputs: another order, names that match nothing, missing
# values, vectors of the wrong length. Values are paired by name or the call
# stops; nothing is paired by position when names say otherwise. The simulator
# is replaced by a function with a known answer.

local_model <- function(fm, env = parent.frame()) {
  testthat::local_mocked_bindings(
    apsim_forward_model = function(sim, parm_paths, output, report = NULL,
                                   ...) {
      function(theta) fm(apsimR:::.apsim_as_theta(theta, parm_paths))
    },
    .env = env)
}

# A and B are the same output, so conflicting values for them show the weights.
abc_model <- function(theta) {
  cbind(A = theta[, 1L], B = theta[, 1L], C = theta[, 2L])
}

fit_abc <- function(..., backend = "optim") {
  apsim_calibrate(apsimx_fixture(), c("a", "b"), 0, 1, output = identity,
                  backend = backend, seed = 1L, ...)
}

# --- parameters and emulator queries -------------------------------------------

test_that("an emulator pairs the columns of `newdata` by name", {
  local_model(function(theta) cbind(Y = 10 * theta[, 1L] + theta[, 2L]))
  em <- apsim_emulate(apsimx_fixture(), c("a", "b"), 0, 1, output = "Y",
                      n = 25L, seed = 1L)
  in_order <- predict(em, data.frame(a = 1, b = 0))
  expect_equal(in_order$mean, 10, tolerance = 1e-2)
  expect_equal(predict(em, data.frame(b = 0, a = 1)), in_order)
  expect_equal(predict(em, c(b = 0, a = 1)), in_order)
  expect_equal(predict(em, matrix(c(1, 0), 1L)), in_order)
  expect_equal(predict(em, data.frame(b = 0, a = factor("1"))), in_order)
  expect_error(predict(em, data.frame(zz = 1, qq = 0)), "`newdata`.*no match for zz, qq")
})

test_that("theta is paired with the parameters by name", {
  as_theta <- apsimR:::.apsim_as_theta
  expect_identical(as_theta(cbind(b = 2, a = 1), c("a", "b")),
                   cbind(a = 1, b = 2))
  expect_error(as_theta(cbind(a = 1, a = 2), c("a", "b")), "used once")
  expect_error(as_theta(c(a = 1, 2), c("a", "b")), "name")
})

test_that("bounds are paired by name and are not recycled or cut", {
  d <- apsim_design(c("a", "b"), c(b = 10, a = 0), c(a = 1, b = 20), n = 5L,
                    seed = 1L)
  expect_true(all(d[, "a"] <= 1) && all(d[, "b"] >= 10))
  verbs <- list(
    function(lo) apsim_design(c("a", "b"), lo, 99),
    function(lo) apsim_sensitivity(apsimx_fixture(), c("a", "b"), lo, 99, "y"),
    function(lo) apsim_calibrate(apsimx_fixture(), c("a", "b"), lo, 99,
                                 c(y = 1), "y"))
  for (verb in verbs) {
    expect_error(verb(c(0, 0, 9)), "`lower`.*aligned to `parm_paths`")
    expect_error(verb(c(a = 0, z = 0)), "no match for z")
    expect_error(verb(NA_real_), "finite")
  }
})

# --- observations --------------------------------------------------------------

test_that("an observation that matches no output stops the calibration", {
  local_model(abc_model)
  for (backend in c("optim", if (is.null(.apsim_pesto_problem())) {
    "ies"
  })) {
    expect_error(fit_abc(observed = c(b = 0.6, a = 0.3, c = 1),
                         backend = backend), "no output named `b`")
  }
  local_model(function(theta) unname(abc_model(theta)))
  expect_error(fit_abc(observed = c(A = 0.2, B = 0.2, C = 0.5)), "names")
  expect_error(fit_abc(observed = c(A = 0.2, A = 0.3)), "used once")
})

test_that("the smoother does not depend on the order of the observations", {
  skip_if_not_installed("PESTO", "0.13.0")
  local_model(function(theta) {
    cbind(Yield = theta[, 1L], Other = 7, Biomass = theta[, 2L])
  })
  m <- fit_abc(observed = c(Biomass = 0.8, Yield = 0.2), backend = "ies")
  expect_equal(m@metadata$posterior_mean, c(a = 0.2, b = 0.8), tolerance = 0.1)
  expect_identical(names(m@metadata$obs_ensemble), c("Biomass", "Yield"))
  expect_equal(m@outputs$predicted, c(0.8, 0.2), tolerance = 0.1)
})

test_that("weights and errors stay with their observation", {
  local_model(abc_model)
  a_of <- function(...) fit_abc(...)@params$a
  # a missing observation takes its own weight and error with it
  missing_first <- c(C = NA, A = 0.2, B = 0.9)
  expect_equal(a_of(observed = missing_first, weights = c(1, 1, 0)), 0.2,
               tolerance = 1e-3)
  expect_equal(a_of(observed = missing_first, obs_sd = c(NA, 0.1, 1000)), 0.2,
               tolerance = 1e-3)
  # names decide, not the order
  o <- c(A = 0.2, B = 0.9, C = 0.5)
  expect_equal(a_of(observed = o, weights = c(C = 1, A = 1, B = 0)), 0.2,
               tolerance = 1e-3)
  expect_equal(a_of(observed = o, obs_sd = c(C = 0.1, A = 0.1, B = 1000)), 0.2,
               tolerance = 1e-3)
  expect_error(a_of(observed = o, weights = c(A = 1, B = 0, z = 1)),
               "no match for z")
})

test_that("unusable weights are refused", {
  local_model(abc_model)
  o <- c(A = 0.2, B = 0.9, C = 0.5)
  expect_error(fit_abc(observed = o, weights = c(1, 0)), "aligned to `observed`")
  expect_error(fit_abc(observed = o, weights = c(1, -1, 1)), "`weights`")
  expect_error(fit_abc(observed = o, weights = c(1, NA, 1)), "`weights`")
  expect_error(fit_abc(observed = o, weights = 0), "`weights`")
  expect_error(fit_abc(observed = o, obs_sd = c(1, NA, 1)), "`obs_sd`")
  skip_if_not_installed("PESTO", "0.13.0")
  expect_error(fit_abc(observed = o, weights = 1, backend = "ies"),
               "`ies` backend does not use `weights`")
})

test_that("an observed zero needs its own standard deviation", {
  local_model(abc_model)
  o <- c(A = 0, B = 0.9, C = 0.5)
  expect_error(fit_abc(observed = o), "`obs_sd`.*A")
  expect_equal(fit_abc(observed = o, obs_sd = 0.1)@params$a, 0.45,
               tolerance = 1e-3)
  expect_equal(fit_abc(observed = o, weights = 1)@params$a, 0.45,
               tolerance = 1e-3)
})

test_that("observed values are numbers, not codes, and are finite", {
  local_model(abc_model)
  o <- stats::setNames(factor(c("0.2", "0.2", "0.5")), c("A", "B", "C"))
  expect_equal(fit_abc(observed = o)@params$a, 0.2, tolerance = 1e-3)
  expect_error(fit_abc(observed = c(A = "low", B = "0.2")), "not a number: low")
  expect_error(fit_abc(observed = c(A = Inf, B = 0.2)), "infinite")
})

test_that("the posterior stays inside the bounds", {
  skip_if_not_installed("PESTO", "0.13.0")
  seen <- new.env()
  local_model(function(theta) {
    seen$range <- range(seen$range, theta)
    cbind(A = theta[, 1L], C = theta[, 2L])
  })
  expect_warning(
    m <- fit_abc(observed = c(A = 1.3, C = 0.5), obs_sd = 0.05,
                 backend = "ies"),
    "bound")
  expect_true(all(m@params$a >= 0 & m@params$a <= 1))
  expect_true(seen$range[1L] >= 0 && seen$range[2L] <= 1)
  expect_equal(m@metadata$obs_ensemble$A, m@params$a)
  expect_equal(m@metadata$n_at_bound[["a"]], sum(m@params$a %in% c(0, 1)))
})

# --- validation ----------------------------------------------------------------

test_that("`by` joins a manifest, and value columns with different names", {
  pred <- data.frame(id = 1:4, y = c(1, 2, 3, 4))
  obs <- data.frame(id = 4:1, y = c(4, 3, 2, 1))
  m <- apsim_manifest("predictions", "x", outputs = pred)
  expect_equal(apsim_validate(m, obs, "y", "y", by = "id")@params$rmse, 0)
  names(obs)[2L] <- "seen"
  expect_equal(apsim_validate(pred, obs, "y", "seen", by = "id")@params$rmse, 0)
  expect_error(apsim_validate(pred$y, obs, observed_col = "seen", by = "id"),
               "`by` needs")
})

test_that("a key pairs each observation with one prediction", {
  pred <- data.frame(id = 1:4, y = c(1, 2, 3, 4))
  obs <- data.frame(id = 1:4, y = c(1, 2, 3, 4))
  expect_error(apsim_validate(rbind(pred, pred), obs, "y", "y", by = "id"),
               "more than one row of `predicted`")
  # replicate observations of one simulated value are each compared with it
  v <- apsim_validate(pred, rbind(obs, obs), "y", "y", by = "id")
  expect_identical(v@params$n, 8L)
})

test_that("observations without a match are reported", {
  pred <- data.frame(id = 1:4, y = c(1, 2, 3, 4))
  expect_warning(
    v <- apsim_validate(pred, data.frame(id = c(3:6, NA), y = 3:7), "y", "y",
                        by = "id"),
    "3 of 5 rows of `observed`")
  expect_identical(v@params$n, 2L)
  expect_identical(v@metadata$n_unmatched, 3L)
  expect_error(apsim_validate(pred, data.frame(id = 8:9, y = 1:2), "y", "y",
                              by = "id"), "no row")
  # simulated days without an observation are the usual case
  expect_no_warning(apsim_validate(pred, pred[2:3, ], "y", "y", by = "id"))
})

test_that("missing values are counted, and infinite ones stop the validation", {
  expect_warning(v <- apsim_validate(c(1, NA, 3, 4), c(1, 2, 3, 4)),
                 "1 of 4 pairs")
  expect_identical(v@metadata$n_missing, 1L)
  expect_error(apsim_validate(c(1, Inf, 3), c(1, 2, 3)), "infinite")
})

test_that("a factor column is read by its labels", {
  obs <- data.frame(y = factor(c("20", "3", "100")))
  expect_equal(apsim_validate(c(20, 3, 100), obs, observed_col = "y")@params$rmse,
               0)
  obs$y <- factor(c("20", "low", "100"))
  expect_error(apsim_validate(c(20, 3, 100), obs, observed_col = "y"),
               "not a number: low")
})

# --- runs ----------------------------------------------------------------------

test_that("runs are bound by the names of their outputs", {
  bind <- apsimR:::.apsim_bind_obs
  expect_identical(bind(list(c(Y = 1, B = 2), c(B = 2, Y = 1))),
                   rbind(c(Y = 1, B = 2), c(1, 2)))
  for (odd in list(c(Y = 1, B = 2), c(B = 1), c(1), c(Y = 1, Y = 2))) {
    m <- bind(list(c(Y = 1), odd))
    expect_true(is.na(m[2L, "Y"]))
    expect_match(attr(m, "failures")[["2"]], "`output` returned")
  }
})

test_that("a report of several simulations is not cut to its last row", {
  two <- data.frame(SimulationName = c("s1", "s2"), Y = c(1, 9))
  expect_error(apsimR:::.apsim_observe_fn("Y")(two), "2 simulations \\(s1, s2\\)")
  pick <- apsimR:::.apsim_observe_fn(function(d) {
    c(Y = d$Y[d$SimulationName == "s1"])
  })
  expect_identical(pick(two), c(Y = 1))
})

# --- response curve and Sobol --------------------------------------------------

test_that("the Mitscherlich fit does not depend on the units of the input", {
  set.seed(1)
  x <- rep(c(0, 40, 80, 120, 160, 200), 3L)
  y <- 1000 + 4000 * (1 - exp(-0.02 * x)) + stats::rnorm(18L, 0, 50)
  fit <- apsimR:::.apsim_fit_response
  base <- fit(x, y, "mitscherlich")
  expect_equal(base$rate, 0.02, tolerance = 0.05)
  for (k in c(1e-6, 1e-3, 1e3)) {
    expect_equal(fit(k * x, y, "mitscherlich"),
                 transform(base, rate = rate / k), tolerance = 1e-5)
  }
})

test_that("an input that does not vary has no response curve", {
  for (response in c("linear", "mitscherlich")) {
    expect_error(apsimR:::.apsim_fit_response(rep(1, 6), 1:6, response),
                 "distinct values")
  }
})

test_that("a response curve reports the rows it could not use", {
  on.exit(apsim_configure(), add = TRUE)
  rate <- c(0, 1, 2, 3, 4)
  y <- c(1, 3, 5, NA, 9)
  local_fake_simulator(run = function(work, extra) {
    write_datastore(db_path(work), list(Report = data.frame(
      SimulationID = 1L, CheckpointID = 1L, N = rate, Y = y)))
    "Finished"
  })
  expect_warning(
    m <- apsim_estimate(apsimx_fixture(), "N", "Y", response = "linear"),
    "1 of 5 rows")
  expect_equal(m@params$slope, 2)
  expect_identical(m@metadata$n, 4L)
})

test_that("a constant output has no Sobol indices, and says so", {
  local_model(function(theta) cbind(Y = rep(3, nrow(theta))))
  run <- function(method) {
    apsim_sensitivity(apsimx_fixture(), c("a", "b"), 0, 1, output = "Y",
                      method = method, sobol_n = 20L, seed = 1L)
  }
  expect_warning(m <- run("both"), "did not change")
  expect_equal(m@params$mu_star, c(0, 0))
  expect_true(all(is.na(m@params$S)) && all(is.na(m@params$T)))
})
