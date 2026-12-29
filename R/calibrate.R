# calibrate.R -- estimate APSIM parameters from observations (the inverse problem).
#
# Calibration is the forward model run backwards: find the parameters whose
# simulated observations best match real data. apsimR ships two real backends over
# the shared `apsim_forward_model()` closure -- a zero-dependency bounded optimiser
# (`stats::optim`, L-BFGS-B) for a point estimate, and PESTO's iterative ensemble
# smoother (`pesto_ies_callback()`)
# for a full posterior parameter ensemble. Both minimise the same weighted
# observation misfit, so multiple targets are handled by one weight vector. The
# result is a `parameters` manifest carrying the estimate (or ensemble), ready for
# the downstream UQ / decision stack.

#' Calibrate APSIM parameters against observations
#'
#' Finds the parameter values, between `lower` and `upper`, at which APSIM's output
#' is closest to the observations. The `ies` backend (default when PESTO is
#' installed) returns an ensemble of parameter sets, whose spread shows how
#' uncertain the estimate is. The `optim` backend returns one estimate by least
#' squares. Several observations are fitted together: pass a named `observed`
#' vector and, optionally, `obs_sd` or `weights` for each.
#'
#' @param sim An `apsim_sim` object or a path to an `.apsimx` file.
#' @param parm_paths Character vector of APSIM node paths to estimate.
#' @param lower,upper Numeric bounds: one value for all parameters, one per
#'   parameter in the order of `parm_paths`, or a vector named by `parm_paths`.
#' @param observed Named numeric vector of observed target values. Each name must
#'   be one that `output` produces; one that is not stops the calibration. Missing
#'   values are left out, with their `obs_sd` and `weights`.
#' @param output Either a `function(report) -> named numeric` reducing a run's
#'   report to the comparable observations, or a character vector of report column
#'   names (see [apsim_forward_model()]).
#' @param obs_sd Numeric observation standard deviation(s): one value for all, one
#'   per observation in the order of `observed`, or a vector with its names. The
#'   default is ten percent of each `|observed|`. An observed zero has no such
#'   default, so give `obs_sd` then. Give it for a value close to zero as well: ten
#'   percent of it is so small that this one observation decides the fit.
#' @param weights Optional misfit weights for the `optim` backend, given in the same
#'   ways as `obs_sd`: zero or more, and not all zero. The default is `1 / obs_sd^2`.
#'   The `ies` backend weights by `1 / obs_sd` and stops if `weights` is given, also
#'   when `"auto"` chose it.
#' @param backend Character: `"auto"` (default -- `ies` if `PESTO` is installed,
#'   else `optim`), `"ies"`, or `"optim"`. `ies` needs `PESTO` 0.13.0 or later
#'   and abstains with an older one.
#' @param n_real Integer ensemble size for the `ies` backend.
#' @param noptmax Integer number of ensemble-smoother iterations (`ies`).
#' @param inflation Numeric in `[0, 1]`: how much of the ensemble's spread the `ies`
#'   backend restores after each iteration. The default `0` restores none. With
#'   fewer parameters than realisations a positive value makes the posterior too
#'   wide: `0.8` made it 3 to 6 times too wide in linear tests with a known
#'   answer. Raise `n_real` instead, to at least 10 per parameter.
#' @param max_runs Integer: the largest number of simulator runs the `optim`
#'   backend may use. At the limit it stops, warns, and returns the best run so
#'   far. Each step needs `2 p + 1` runs for `p` parameters. The `ies` backend
#'   uses about `n_real * (noptmax + 1)` runs and ignores this limit.
#' @param report Character report-table name, or `NULL` for the first report.
#' @param max_fail_frac Numeric in `[0, 1]`: the largest share of the `n_real`
#'   parameter sets that may fail in the `ies` backend. With fewer it warns, and
#'   returns only the sets that ran every time; with more it abstains. The
#'   settings that failed are in `metadata$failed`.
#' @param seed Optional integer RNG seed (prior ensemble / reproducibility).
#'
#' @section Bounds in the `ies` backend:
#' The smoother can move a parameter set out of the box. The simulator then runs
#' at the nearest point of the box, and that point is returned.
#' `metadata$n_at_bound` counts such sets for each parameter. You are warned when
#' they are more than half: the bound and not the data then sets the estimate.
#'
#' @section How the `optim` backend searches:
#' It starts at the centre of the box and works on parameters scaled to
#' `[0, 1]`, first with gradient steps of 1% of each range and then, from the best
#' point, with steps of 0.1%. The output of a simulator moves in small jumps, and
#' much smaller steps would measure those jumps instead of the slope. No setting is run twice. The estimate is the best run.
#' A failed run is scored as a very poor fit, so that the search turns away from
#' it, and you are warned; `max_fail_frac` does not apply. If the first run fails
#' there is no result. The result's `metadata` gives
#' `n_runs`, `n_failures` and `stopped_at_limit`.
#'
#' @returns An `apsim_manifest` with `inferential_target = "parameters"` whose
#'   `params` holds the point estimate (`optim`) or the posterior ensemble
#'   (`ies`), or an [apsim_abstention()] when the simulator (or, for `ies`, PESTO)
#'   is unavailable.
#'
#' @examplesIf apsimR::apsim_available()
#' # A calibration runs the simulator many times, so the example is wrapped in
#' # \dontrun{}; see the package vignette for a runnable walk-through.
#' \dontrun{
#' f <- apsim_example("Wheat")
#' if (!is.na(f)) {
#'   apsim_calibrate(
#'     f, parm_paths = "[Fertilise at sowing].Script.Amount",
#'     lower = 0, upper = 250, observed = c(Yield = 2200), output = "Yield",
#'     backend = "optim", seed = 1L)
#' }
#' }
#'
#' @export
apsim_calibrate <- function(sim, parm_paths, lower, upper, observed, output,
                            obs_sd = NULL, weights = NULL,
                            backend = c("auto", "ies", "optim"),
                            n_real = 50L, noptmax = 4L, inflation = 0,
                            max_runs = 200L, report = NULL,
                            max_fail_frac = 0.1, seed = NULL) {
  backend <- match.arg(backend)
  max_fail_frac <- .apsim_fail_limit(max_fail_frac)
  if (!is.numeric(max_runs) || length(max_runs) != 1L || is.na(max_runs) ||
      max_runs < 1 || max_runs != round(max_runs)) {
    stop("`max_runs` must be a single positive whole number.", call. = FALSE)
  }
  parm_paths <- as.character(parm_paths)
  npar <- length(parm_paths)
  box <- .apsim_bounds(lower, upper, parm_paths)
  lower <- box$lower
  upper <- box$upper
  targets <- .apsim_targets(observed, obs_sd, weights)
  observed <- targets$observed
  weights <- targets$weights

  if (backend == "auto") {
    backend <- if (requireNamespace("PESTO", quietly = TRUE)) "ies" else "optim"
  }
  if (backend == "ies" && !is.null(problem <- .apsim_pesto_problem())) {
    return(apsim_abstention(
      "feature_unsupported",
      paste0("the `ies` backend ", problem, "; install it or use backend = 'optim'"),
      scope = "apsim_calibrate"))
  }

  if (backend == "ies" && !is.null(weights)) {
    stop("the `ies` backend does not use `weights`; give `obs_sd`, or use ",
         "backend = \"optim\". (`ies` is the default when PESTO is installed.)",
         call. = FALSE)
  }
  obs_sd <- .apsim_obs_sd(targets$obs_sd, observed, needed = is.null(weights))

  if (!is.function(output)) {
    .apsim_check_outputs(as.character(output), names(observed))
  }

  fm <- apsim_forward_model(sim, parm_paths, output = output, report = report)
  if (is_apsim_abstention(fm)) {
    return(fm)
  }

  if (backend == "optim") {
    .apsim_calibrate_optim(fm, parm_paths, lower, upper, observed, obs_sd,
                           weights, seed, as.integer(max_runs))
  } else {
    .apsim_calibrate_ies(fm, parm_paths, lower, upper, observed, obs_sd,
                         n_real, noptmax, inflation, seed, max_fail_frac)
  }
}

# --- shared input handling ---------------------------------------------------

#' Check the observations, and keep each with its error and weight
#'
#' @returns A list of `observed`, `obs_sd` and `weights` without the missing
#'   observations; the last two are `NULL` when not given.
#' @noRd
#' @keywords internal
.apsim_targets <- function(observed, obs_sd = NULL, weights = NULL) {
  nm <- names(observed)
  if (!length(observed) || is.null(nm) || anyNA(nm) || any(!nzchar(nm))) {
    stop("`observed` must be a non-empty named numeric vector.", call. = FALSE)
  }
  if (anyDuplicated(nm)) {
    stop("each name of `observed` can be used once.", call. = FALSE)
  }
  observed <- .apsim_numbers(observed, "observed")
  if (any(is.infinite(observed))) {
    stop("`observed` holds infinite values.", call. = FALSE)
  }
  keep <- !is.na(observed)
  if (!any(keep)) {
    stop("every value of `observed` is missing.", call. = FALSE)
  }
  aligned <- function(x, what) {
    if (!is.null(x)) .apsim_align_values(x, nm, what, "observed")[keep]
  }
  obs_sd <- aligned(obs_sd, "obs_sd")
  weights <- aligned(weights, "weights")
  if (!is.null(weights) &&
      (any(!is.finite(weights)) || any(weights < 0) || all(weights == 0))) {
    stop("`weights` must be finite, zero or more, and not all zero.",
         call. = FALSE)
  }
  list(observed = observed[keep], obs_sd = obs_sd, weights = weights)
}

#' Default / validate observation standard deviations
#'
#' @param needed Logical: is an observed zero without a standard deviation an
#'   error? It is not when `weights` are given; its default is then `NA`.
#' @noRd
#' @keywords internal
.apsim_obs_sd <- function(obs_sd, observed, needed = TRUE) {
  if (is.null(obs_sd)) {
    zero <- !is.finite(1 / (0.1 * observed)^2)
    if (needed && any(zero)) {
      stop("give `obs_sd`: its default, ten percent of the observed value, is 0 for ",
           paste(names(observed)[zero], collapse = ", "), ".", call. = FALSE)
    }
    return(ifelse(zero, NA_real_, 0.1 * abs(observed)))
  }
  obs_sd <- .apsim_align_values(obs_sd, names(observed), "obs_sd", "observed")
  if (any(!is.finite(obs_sd)) || any(obs_sd <= 0)) {
    stop("`obs_sd` must be positive and finite.", call. = FALSE)
  }
  obs_sd
}

#' Stop when an observation has no output of its name
#' @noRd
#' @keywords internal
.apsim_check_outputs <- function(have, wanted) {
  absent <- setdiff(wanted, have)
  if (length(absent)) {
    stop("no output named ", paste0("`", absent, "`", collapse = ", "),
         ", as in `observed`; the outputs are: ", paste(have, collapse = ", "),
         ".", call. = FALSE)
  }
}

#' Take the observed targets out of the forward model's result, by name
#'
#' @param out The matrix a forward model returned.
#' @param wanted Character vector: the names of the observations.
#' @returns The columns `wanted` of `out`, in that order.
#' @noRd
#' @keywords internal
.apsim_align_pred <- function(out, wanted) {
  have <- colnames(out)
  if (is.null(have)) {
    if (ncol(out) == 1L && length(wanted) == 1L) {
      colnames(out) <- wanted
      return(out)
    }
    stop("the values that `output` returns need names, to pair them with ",
         "`observed`.", call. = FALSE)
  }
  .apsim_check_outputs(have, wanted)
  twice <- intersect(wanted, have[duplicated(have)])
  if (length(twice)) {
    stop("`output` returns more than one value named ",
         paste0("`", twice, "`", collapse = ", "), ".", call. = FALSE)
  }
  out[, wanted, drop = FALSE]
}

# --- optim backend -----------------------------------------------------------

# Gradient steps of the two passes of the optimiser, as a share of each
# parameter's range, and the number of decimals of that share that make two
# settings different. A setting that was run before is not run again: near its
# end, `optim()` repeats itself. The second pass ends when a step improves the
# misfit by less than a ten-thousandth.
.APSIM_GRADIENT_STEPS <- c(0.01, 0.001)
.APSIM_LAST_GAIN <- 1e-4
.APSIM_SHARE_DECIMALS <- 6L

#' Bounded least-squares point estimate via `stats::optim`
#'
#' Keeps its own record of the search (runs, failures, the best run), so the
#' limit on runs can stop `optim()` without losing what was found.
#' @noRd
#' @keywords internal
.apsim_calibrate_optim <- function(fm, parm_paths, lower, upper, observed,
                                   obs_sd, weights, seed, max_runs = 200L) {
  if (!is.null(seed)) {
    set.seed(as.integer(seed))
  }
  w <- if (is.null(weights)) 1 / obs_sd^2 else weights
  npar <- length(parm_paths)
  runs <- new.env(parent = emptyenv())
  runs$n <- 0L
  runs$failed <- 0L
  runs$worst <- 0
  runs$cause <- character(0)
  runs$best <- NULL
  runs$seen <- list()
  objective <- function(u) {
    u <- round(u, .APSIM_SHARE_DECIMALS)
    key <- paste(u, collapse = " ")
    if (is.null(runs$seen[[key]])) {
      runs$seen[[key]] <- misfit(u)
    }
    runs$seen[[key]]
  }
  misfit <- function(u) {
    if (runs$n >= max_runs) {
      stop(errorCondition("limit reached", class = "apsimR_run_limit"))
    }
    theta <- lower + u * (upper - lower)
    runs$n <- runs$n + 1L
    pred <- tryCatch(
      .apsim_align_pred(fm(matrix(theta, nrow = 1L)), names(observed))[1L, ],
      apsimR_all_runs_failed = function(e) {
        runs$cause <- c(runs$cause, sub(".*First failure: ", "",
                                        conditionMessage(e)))
        NA_real_
      })
    if (any(!is.finite(pred))) {
      runs$failed <- runs$failed + 1L
      if (is.null(runs$best)) {
        stop(errorCondition("no start", class = "apsimR_no_start"))
      }
      return(10 * runs$worst + 1)
    }
    value <- sum(w * (pred - observed)^2)
    runs$worst <- max(runs$worst, value)
    if (is.null(runs$best) || value < runs$best$value) {
      runs$best <- list(value = value, theta = theta, pred = pred)
    }
    value
  }
  pass <- function(op, step) {
    at <- if (is.null(runs$best)) {
      rep(0.5, npar)
    } else {
      (runs$best$theta - lower) / (upper - lower)
    }
    stats::optim(pmin(pmax(at, 0), 1), objective, method = "L-BFGS-B",
                 lower = rep(0, npar), upper = rep(1, npar),
                 control = c(
                   list(ndeps = rep(step, npar)),
                   if (!is.null(op)) {
                     list(factr = .APSIM_LAST_GAIN / .Machine$double.eps)
                   }))
  }
  op <- tryCatch(
    Reduce(pass, .APSIM_GRADIENT_STEPS, NULL),
    apsimR_run_limit = function(e) {
      list(convergence = 1L, message = "stopped at the limit on simulator runs")
    },
    apsimR_no_start = function(e) NULL)
  if (is.null(op)) {
    return(apsim_abstention(
      "run_failed",
      paste(c("the first run, at the centre of the box, failed", runs$cause),
            collapse = ": "),
      scope = "apsim_calibrate"))
  }
  stopped <- identical(op$message, "stopped at the limit on simulator runs")
  if (grepl("ABNORMAL_TERMINATION_IN_LNSRCH", op$message, fixed = TRUE)) {
    # the line search found nothing better at the resolution of the search
    op <- list(convergence = 0L, message = "no better setting was found")
  }
  if (stopped) {
    warning(sprintf(paste0("the optimiser stopped at the limit of %d simulator ",
                           "runs (`max_runs`) before it finished; the estimate ",
                           "is the best of those runs."), max_runs),
            call. = FALSE)
  }
  .apsim_judge_failures(
    runs$failed, runs$n, 1, "APSIM runs",
    "they counted as bad fits", cause = runs$cause, scope = "apsim_calibrate")
  est <- stats::setNames(runs$best$theta, parm_paths)
  pred_at <- runs$best$pred

  params <- as.data.frame(as.list(est), check.names = FALSE)
  apsim_manifest(
    "parameters", "apsim:calibrate:optim", params = params,
    outputs = data.frame(target = names(observed), observed = observed,
                         predicted = unname(pred_at), row.names = NULL),
    metadata = list(backend = "optim", objective = runs$best$value,
                    convergence = op$convergence, message = op$message,
                    n_runs = runs$n, n_failures = runs$failed,
                    stopped_at_limit = stopped,
                    obs_sd = obs_sd, weights = w,
                    obs_target = observed, obs_weights = w),
    seed = if (is.null(seed)) NA_integer_ else as.integer(seed))
}

# --- ies backend -------------------------------------------------------------

#' Posterior parameter ensemble via PESTO's iterative ensemble smoother
#' @noRd
#' @keywords internal
.apsim_calibrate_ies <- function(fm, parm_paths, lower, upper, observed, obs_sd,
                                 n_real, noptmax, inflation, seed,
                                 max_fail_frac = 1) {
  prior <- apsim_design(parm_paths, lower, upper, n = n_real, method = "lhs",
                        seed = seed)
  infl <- if (inflation > 0) {
    PESTO::pesto_inflation("rtps", alpha = inflation)
  } else {
    NULL
  }
  causes <- new.env(parent = emptyenv())
  into_box <- function(theta) {
    theta <- as.matrix(theta)
    limit <- function(b) matrix(b, nrow(theta), length(b), byrow = TRUE)
    theta[] <- pmin(pmax(theta, limit(lower)), limit(upper))
    colnames(theta) <- parm_paths
    theta
  }
  # PESTO's result need not hold the sets that failed, so note them here
  note <- function(theta, bad, why) {
    causes$sets <- rbind(causes$sets, as.matrix(theta)[bad, , drop = FALSE])
    causes$all <- c(causes$all, why)
  }
  listening <- function(theta) {
    theta <- into_box(theta)
    out <- withCallingHandlers(fm(theta), apsimR_all_runs_failed = function(e) {
      note(theta, TRUE, conditionMessage(e))
    })
    why <- stats::na.omit(attr(out, "failures"))
    # Versions of PESTO before 0.12.1 pair outputs with observations by
    # position. PESTO also takes an error for a failed run, so this one leaves as
    # another kind of condition.
    out <- tryCatch(.apsim_align_pred(as.matrix(out), names(observed)),
                    error = function(e) {
                      signalCondition(structure(
                        class = c("apsimR_bad_target", "condition"),
                        list(message = conditionMessage(e), call = NULL)))
                    })
    note(theta, rowSums(!is.finite(out)) > 0L, why)
    out
  }
  res <- tryCatch(
    withCallingHandlers(
      PESTO::pesto_ies_callback(
        forward_model = listening, prior_ensemble = prior,
        obs = observed, obs_sd = obs_sd, noptmax = as.integer(noptmax),
        inflation = infl, on_failure = "na", verbose = FALSE),
      # reported below, with the simulator's message
      pesto_missed_update_warning = function(w) invokeRestart("muffleWarning")),
    apsimR_bad_target = function(e) e,
    error = function(e) e)
  if (inherits(res, "apsimR_bad_target")) {
    stop(conditionMessage(res), call. = FALSE)
  }
  if (inherits(res, "error")) {
    return(apsim_abstention("run_failed", conditionMessage(res),
                            scope = "apsim_calibrate"))
  }
  if (is.null(res$par_ensemble)) {
    return(apsim_abstention(
      "run_failed",
      paste(c("PESTO could not update the ensemble", res$detail, causes$all[1L]),
            collapse = ": "),
      scope = "apsim_calibrate"))
  }
  post <- as.data.frame(res$par_ensemble)
  missed <- post[["real_name"]] %in% sprintf("real_%d", res$missed_update)
  post[["real_name"]] <- NULL
  names(post) <- parm_paths
  obs_ens <- as.data.frame(res$obs_ensemble)
  obs_ens <- obs_ens[, vapply(obs_ens, is.numeric, logical(1L)), drop = FALSE]
  ran <- !missed & rowSums(!is.finite(as.matrix(obs_ens))) == 0L
  # older versions of PESTO run a set that failed again at each iteration
  failed <- as.data.frame(unique(causes$sets))
  names(failed) <- parm_paths
  row.names(failed) <- NULL
  n_failed <- as.integer(round(res$failure_rate * res$n_forward_evals))
  judged <- .apsim_judge_failures(
    nrow(prior) - sum(ran), nrow(prior), max_fail_frac, "parameter sets",
    sprintf("%d are returned", sum(ran)),
    cause = causes$all, scope = "apsim_calibrate")
  if (!is.null(judged)) {
    return(judged)
  }
  post <- post[ran, , drop = FALSE]
  row.names(post) <- NULL
  boxed <- into_box(post)
  n_at_bound <- colSums(boxed != as.matrix(post))
  post[] <- boxed
  stuck <- n_at_bound > nrow(post) / 2
  if (any(stuck)) {
    warning(sprintf(paste0("more than half of the parameter sets were moved ",
                           "back to a bound of %s: the bound, not the data, ",
                           "sets the estimate."),
                    paste(parm_paths[stuck], collapse = ", ")), call. = FALSE)
  }
  obs_ens <- obs_ens[ran, , drop = FALSE]
  row.names(obs_ens) <- NULL
  phi <- as.data.frame(res$phi)
  phi_final <- if ("phi" %in% names(phi) && nrow(phi)) {
    mean(phi$phi[phi$iteration == max(phi$iteration)], na.rm = TRUE)
  } else {
    NA_real_
  }
  post_mean <- vapply(post, mean, numeric(1L), na.rm = TRUE)

  obs_mean <- colMeans(as.matrix(obs_ens))
  pred_mean <- obs_mean[names(observed)]

  apsim_manifest(
    "parameters", "apsim:calibrate:ies", params = post,
    outputs = data.frame(target = names(observed), observed = observed,
                         predicted = unname(pred_mean),
                         row.names = NULL),
    # The simulated-observation ensemble and the assimilation context are kept
    # alongside the posterior, not summarised away: they are the payload PESTO's
    # ensemble contract needs, so discarding them here is what left
    # `as_pesto_manifest()` with nothing to bridge (audit F1).
    metadata = list(backend = "ies", n_real = nrow(post), noptmax = noptmax,
                    inflation = inflation, phi_final = phi_final,
                    n_forward_evals = res$n_forward_evals,
                    failure_rate = res$failure_rate,
                    n_runs = res$n_forward_evals, n_failures = n_failed,
                    failed = failed, n_at_bound = n_at_bound,
                    posterior_mean = post_mean, obs_sd = obs_sd,
                    obs_ensemble = obs_ens, obs_target = res$obs_target,
                    obs_weights = res$weights),
    seed = if (is.null(seed)) NA_integer_ else as.integer(seed))
}
