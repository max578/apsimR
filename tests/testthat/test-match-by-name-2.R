# The same class of fault in the other verbs, and the routes around the names.

named_model <- function(theta) {
  cbind(Yield = theta[, 1L], Flower = ifelse(theta[, 1L] > 0.5, NA, 1),
        Biomass = 10 * theta[, 2L])
}

local_model <- function(fm, env = parent.frame()) {
  testthat::local_mocked_bindings(
    apsim_forward_model = function(sim, parm_paths, output, report = NULL,
                                   ...) {
      function(theta) fm(apsimR:::.apsim_as_theta(theta, parm_paths))
    },
    .env = env)
}

test_that("PESTO can call the forward model with an ensemble that has no names", {
  as_theta <- apsimR:::.apsim_as_theta
  expect_identical(as_theta(cbind(par1 = 1, par2 = 2), c("a", "b")),
                   cbind(a = 1, b = 2))
  expect_error(as_theta(cbind(par2 = 1, par1 = 2), c("a", "b")), "no match")
  skip_if_not_installed("PESTO", "0.13.0")
  set.seed(1)
  fm <- function(theta) named_model(as_theta(theta, c("a", "b")))[, c(1L, 3L)]
  res <- suppressWarnings(PESTO::pesto_ies_callback(
    fm, matrix(stats::runif(60), 30L, 2L), obs = c(Yield = 0.6, Biomass = 6),
    obs_sd = c(0.03, 0.3), verbose = FALSE))
  expect_equal(mean(res$par_ensemble$par1), 0.6, tolerance = 0.05)
})

test_that("a table of settings keeps the digits of its numbers", {
  th <- apsimR:::.apsim_as_theta(
    data.frame(n = c(0.123456789, 100), d = c("1-Jan", "2-Jan")), c("n", "d"))
  expect_identical(th[, "n"], c("0.123456789", "100"))
  expect_equal(apsimR:::.apsim_as_theta(data.frame(a = TRUE, b = 0.5),
                                        c("a", "b")), cbind(a = 1, b = 0.5))
})

test_that("a reducer given by the caller sees all rows of the report", {
  two <- data.frame(SimulationName = c("s1", "s2"), Y = c(1, 9))
  expect_identical(apsimR:::.apsim_observe_fn("Y", reduce = max)(two), c(Y = 9))
  expect_error(apsimR:::.apsim_observe_fn("Y")(two), "2 simulations")
})

test_that("outputs have a name each or none", {
  bind <- apsimR:::.apsim_bind_obs
  expect_error(bind(list(c(Y = 1, 2), c(Y = 3, 4))), "name")
  expect_identical(bind(list(c(1, 2), c(3, 4))), rbind(c(1, 2), c(3, 4)))
})

test_that("a set that only lacks an output nobody observed has not failed", {
  skip_if_not_installed("PESTO", "0.13.0")
  local_model(named_model)
  m <- apsim_calibrate(apsimx_fixture(), c("a", "b"), 0, 1,
                       observed = c(Yield = 0.6, Biomass = 6),
                       output = function(d) d, backend = "ies", seed = 1L)
  expect_identical(nrow(m@metadata$failed), 0L)
  expect_identical(m@metadata$n_real, 50L)
})

test_that("a name missing from the output columns stops before any run", {
  ran <- FALSE
  local_model(function(theta) {
    ran <<- TRUE
    named_model(theta)
  })
  expect_error(
    apsim_calibrate(apsimx_fixture(), c("a", "b"), 0, 1,
                    observed = c(yield = 0.6), output = c("Yield", "Biomass"),
                    backend = "optim"),
    "no output named `yield`")
  expect_false(ran)
})

test_that("the default error of a value too close to zero is refused", {
  local_model(named_model)
  expect_error(
    apsim_calibrate(apsimx_fixture(), c("a", "b"), 0, 1,
                    observed = c(Yield = 1e-170, Biomass = 5),
                    output = c("Yield", "Biomass"), backend = "optim"),
    "`obs_sd`.*Yield")
})

test_that("a treatment study takes one value per arm and reads factors by label", {
  local_model(function(theta) {
    theta <- matrix(as.numeric(theta), ncol = 2L)
    cbind(Y = theta[, 1L] * (1 + theta[, 2L] / 100) + theta[, 2L])
  })
  units <- data.frame(pop = c(80, 120, 160, 200))
  study <- function(...) {
    args <- utils::modifyList(
      list(sim = apsimx_fixture(), treatment = "trt", control = 0,
           treated = 150, units = units, output = "Y", seed = 1L), list(...))
    do.call(apsim_ground_truth, args)
  }
  truth <- study()@truth$ite
  expect_equal(truth, c(270, 330, 390, 450))
  expect_error(study(control = c(0, 100)), "`control`.*one value")
  expect_error(study(treated = numeric(0)), "`treated`.*one value")
  expect_equal(study(control = factor("0"), treated = factor("150"))@truth$ite,
               truth)
  seen <- NULL
  local_model(function(theta) {
    seen <<- theta
    cbind(Y = seq_len(nrow(theta)))
  })
  study(units = data.frame(pop = c(80.123456789, 100), day = c("1-Jan", "2-Jan")))
  expect_identical(unname(seen[1L, 2L]), "80.123456789")
  expect_error(study(prob = c(0.1, 0.9)), "`prob`")
  expect_error(study(prob = 1.2), "`prob`")
  expect_error(study(target = "Z"), "`target`.*Y")
})

test_that("`target` names one output, and a single output needs no name", {
  local_model(function(theta) cbind(P = theta[, 1L], Q = theta[, 2L]))
  em <- function(...) {
    apsim_emulate(apsimx_fixture(), c("a", "b"), 0, 1, output = c("P", "Q"),
                  n = 10L, seed = 1L, ...)
  }
  sa <- function(...) {
    apsim_sensitivity(apsimx_fixture(), c("a", "b"), 0, 1,
                      output = c("P", "Q"), seed = 1L, ...)
  }
  for (verb in list(em, sa)) {
    expect_error(verb(target = "Zed"), "`target`.*P, Q")
    expect_error(verb(target = c("P", "Q")), "`target`")
  }
  expect_gt(sa(target = "Q")@params$mu_star[2L], 0.5)
  local_model(function(theta) matrix(10 * theta[, 1L] + theta[, 2L]))
  expect_equal(sa()@params$mu_star, c(10, 1), tolerance = 1e-6)
  expect_equal(predict(em(), data.frame(a = 1, b = 0))$mean, 10,
               tolerance = 0.05)
})

test_that("the pesto emulator can be trained and predicts", {
  skip_if_not_installed("PESTO", "0.13.0")
  local_model(function(theta) cbind(Y = 1000 + 10 * theta[, 1L] + theta[, 2L]))
  em <- apsim_emulate(apsimx_fixture(), c("a", "b"), 0, 1, output = "Y",
                      n = 25L, backend = "pesto", seed = 1L)
  expect_equal(predict(em, data.frame(b = 0.5, a = 0.5))$mean, 1005.5,
               tolerance = 1e-3)
  expect_error(predict(em, data.frame(a = "low", b = 0)), "not a number: low")
})

test_that("a missing key matches no missing key", {
  expect_warning(
    v <- apsim_validate(data.frame(id = c(1, 2, NA), y = c(1, 2, 50)),
                        data.frame(id = c(1, 2, NA), y = c(1, 2, 3)), "y", "y",
                        by = "id"), "1 of 3 rows")
  expect_equal(v@params$rmse, 0)
})

test_that("changes sent to a server have names", {
  srv <- structure(list(open = TRUE, con = NULL), class = "apsim_server")
  expect_error(apsim_run(srv, list(5)), "`changes`")
  expect_error(apsim_run(srv, list(a = 1, 5)), "`changes`")
})
