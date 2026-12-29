# An installed PESTO that is too old must be refused, not used.

calls <- function() {
  list(
    ies = apsim_calibrate(apsimx_fixture(), "[X].p", 0, 1, observed = c(y = 1),
                          output = "y", backend = "ies"),
    pesto = apsim_emulate(apsimx_fixture(), "[X].p", 0, 1, output = "y",
                          backend = "pesto"),
    manifest = as_pesto_manifest(apsim_ensemble_manifest_fixture()))
}

test_that("PESTO before the minimum version is refused with both versions named", {
  local_mocked_bindings(
    .apsim_pesto_version = function() package_version("0.12.1"))
  for (a in calls()) {
    expect_true(is_apsim_abstention(a))
    expect_match(a$detail, "needs PESTO 0.13.0 or later, and version 0.12.1 is",
                 fixed = TRUE)
  }
})

test_that("a missing PESTO is reported as not installed", {
  local_mocked_bindings(.apsim_pesto_version = function() NULL)
  for (a in calls()) {
    expect_true(is_apsim_abstention(a))
    expect_match(a$detail, "not installed", fixed = TRUE)
  }
})

test_that("the default backend does not change to `optim` when PESTO is too old", {
  skip_if_not_installed("PESTO")
  local_mocked_bindings(
    .apsim_pesto_version = function() package_version("0.12.1"))
  a <- apsim_calibrate(apsimx_fixture(), "[X].p", 0, 1, observed = c(y = 1),
                       output = "y")
  expect_true(is_apsim_abstention(a))
  expect_match(a$detail, "version 0.12.1 is installed", fixed = TRUE)
})

test_that("the minimum version itself and later ones are accepted", {
  for (v in c("0.13.0", "0.13.0.9000", "1.0.0")) {
    local_mocked_bindings(.apsim_pesto_version = function() package_version(v))
    expect_null(.apsim_pesto_problem())
  }
})

test_that("the code and DESCRIPTION name the same minimum version", {
  suggests <- utils::packageDescription("apsimR")$Suggests
  expect_match(suggests, sprintf("PESTO (>= %s)", .PESTO_MIN), fixed = TRUE)
})
