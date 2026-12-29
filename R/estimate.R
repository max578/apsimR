# estimate.R -- run APSIM across an input and fit a reduced-form mechanism.
#
# A process model is too rich to hand downstream as-is; `apsim_estimate()` runs
# the simulator over a file whose report varies an input (for example N rate) and
# fits an interpretable dose-response to the (input, outcome) pairs -- by default
# a saturating Mitscherlich curve, the canonical N-response form. The fitted
# parameters become a `parameters` manifest a causal / decision member can read.

#' Fit a reduced-form response to (x, y)
#'
#' Pure numeric fit, separated so it is testable without the simulator.
#'
#' @param x,y Finite numeric vectors of equal length.
#' @param response Character: `"mitscherlich"` or `"linear"`.
#' @returns A one-row `data.frame` of fitted parameters.
#' @noRd
#' @keywords internal
.apsim_fit_response <- function(x, y, response) {
  need <- if (response == "linear") 2L else 3L
  if (length(unique(x)) < need) {
    stop(sprintf(paste0("the input takes %d distinct values; a %s response ",
                        "needs at least %d."),
                 length(unique(x)), response, need), call. = FALSE)
  }
  if (response == "linear") {
    co <- stats::coef(stats::lm(y ~ x))
    return(data.frame(intercept = unname(co[[1]]), slope = unname(co[[2]])))
  }
  # Mitscherlich saturating response: y = y0 + ymax * (1 - exp(-rate * x)).
  # Fitted on x as a share of its largest value, so that the units of x do not
  # matter. For a given rate the curve is linear in the other two parameters;
  # the search starts at the best rate of a grid.
  span <- max(abs(x))
  z <- x / span
  at_rate <- function(rate) {
    stats::lm.fit(cbind(1, 1 - exp(-rate * z)), y)
  }
  rates <- 10^seq(-1, 2, by = 0.125)
  rate <- rates[[which.min(vapply(rates, function(r) {
    sum(at_rate(r)$residuals^2)
  }, numeric(1L)))]]
  start <- stats::setNames(c(at_rate(rate)$coefficients, rate),
                           c("y0", "ymax", "rate"))
  fit <- stats::nls(y ~ y0 + ymax * (1 - exp(-rate * z)), start = start,
                    control = stats::nls.control(maxiter = 100))
  co <- as.list(stats::coef(fit))
  data.frame(ymax = co$ymax, rate = co$rate / span, y0 = co$y0)
}

#' Fit a response curve to simulated output
#'
#' Runs the file and fits a curve of the output `y` on the input `x`. The file must
#' vary `x` itself, for example as a factorial over nitrogen rates. The default
#' curve levels off as `x` increases. Rows with a missing value are left out, with a
#' warning.
#'
#' @param sim An `apsim_sim` object or a path to an `.apsimx` file.
#' @param x Character name of the input column in the report.
#' @param y Character name of the outcome column in the report.
#' @param response Character: `"mitscherlich"` (default, a curve that levels off)
#'   or `"linear"`.
#' @param report Character report-table name, or `NULL` for the first report.
#'
#' @returns An `apsim_manifest` with `inferential_target = "parameters"`, or an
#'   `apsim_abstention`.
#'
#' @examplesIf apsimR::apsim_available()
#' f <- apsim_example("Wheat")
#' if (!is.na(f)) {
#'   # apsim_estimate(f, x = "Nitrogen", y = "Yield")
#'   apsim_available()
#' }
#'
#' @export
apsim_estimate <- function(sim, x, y, response = c("mitscherlich", "linear"),
                           report = NULL) {
  response <- match.arg(response)
  s <- .as_apsim_sim(sim)
  run <- .apsim_run(s@file)
  if (is_apsim_abstention(run)) {
    return(run)
  }
  on.exit(unlink(run$dir, recursive = TRUE, force = TRUE), add = TRUE)
  d <- apsim_read(run$db, report = report)
  if (!all(c(x, y) %in% names(d))) {
    stop("`x` (", x, ") and `y` (", y, ") must both be columns of the report; ",
         "have: ", paste(names(d), collapse = ", "), ".", call. = FALSE)
  }
  x_val <- .apsim_numbers(d[[x]], x)
  y_val <- .apsim_numbers(d[[y]], y)
  if (any(is.infinite(c(x_val, y_val)))) {
    stop("`x` (", x, ") or `y` (", y, ") holds infinite values.", call. = FALSE)
  }
  ok <- !is.na(x_val) & !is.na(y_val)
  if (!all(ok)) {
    warning(sprintf("%d of %d rows of the report have a missing value and were left out.",
                    sum(!ok), length(ok)), call. = FALSE)
  }
  params <- .apsim_fit_response(x_val[ok], y_val[ok], response)
  apsim_manifest(
    "parameters", paste0("apsim:estimate:", response), params = params,
    metadata = list(response = response, x = x, y = y, n = sum(ok)))
}
