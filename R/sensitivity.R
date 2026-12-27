# sensitivity.R -- global sensitivity analysis of an APSIM output.
#
# Which inputs matter, and how much? Sensitivity analysis answers that by varying
# the parameters across their ranges and decomposing the variation they induce in
# a chosen output. apsimR runs the two standard global methods over the shared
# forward model, using the `sensitivity` package's design/`tell` split so the
# expensive APSIM runs are decoupled from index estimation: Morris elementary
# effects for cheap screening (`r * (p + 1)` runs -- rank the factors, find the
# negligible ones), and Sobol-Jansen variance decomposition for a quantitative
# first-order / total-effect split (`n * (p + 2)` runs -- the precise but costly
# follow-up). A failed run takes its block with it: the trajectory (Morris) or the
# base row (Sobol) it belongs to. Both estimators average over those blocks, so
# the rest stay exact. The loss is warned about and recorded (see failures.R).

# --- public entry point ------------------------------------------------------

#' Global sensitivity analysis of an APSIM output
#'
#' Quantifies how the `parm_paths` parameters drive a single scalar APSIM output
#' over the box `[lower, upper]`. Morris screening (default) ranks the factors by
#' mean absolute elementary effect (`mu_star`) and flags interaction / non-linearity
#' (`sigma`) cheaply; the Sobol-Jansen method decomposes the output variance into
#' first-order (`S`) and total (`T`) indices at a higher run cost. The two stages
#' use the `sensitivity` package over [apsim_forward_model()].
#'
#' @param sim An `apsim_sim` object or a path to an `.apsimx` file.
#' @param parm_paths Character vector of APSIM node paths (the factors).
#' @param lower,upper Numeric bounds: one value for all parameters, one per
#'   parameter in the order of `parm_paths`, or a vector named by `parm_paths`.
#' @param output A `function(report) -> named numeric` or report column name(s)
#'   identifying the output (see [apsim_forward_model()]).
#' @param target Character naming the single output column to analyse when
#'   `output` yields several; defaults to the first.
#' @param method Character: `"morris"` (default), `"sobol"` (at least two
#'   parameters), or `"both"`.
#' @param morris_r Integer number of Morris elementary-effect repetitions.
#' @param morris_levels Integer Morris grid levels.
#' @param sobol_n Integer base sample size for Sobol (total runs `n * (p + 2)`).
#' @param nboot Integer bootstrap replicates for Sobol confidence intervals.
#' @param report Character report-table name, or `NULL` for the first report.
#' @param max_fail_frac Numeric in `[0, 1]`: the largest share of failed simulator
#'   runs to accept. With fewer failures the runs are left out, with a warning;
#'   with more, the function abstains.
#' @param seed Optional integer RNG seed.
#'
#' @section Failed runs:
#' A run fails when the simulator stops, or its output is missing or not finite.
#' Failed runs are never filled in. A Morris trajectory or a Sobol
#' base row that contains one is left out whole; the others are used as they are.
#' When fewer than half of them remain there is no result.
#' The result's `metadata` counts the failures (`n_failures`), lists the
#' settings that failed (`failed`) and says how many trajectories
#' (`n_trajectories`) and base rows (`n_base`) were used. Failures are seldom
#' spread at random: look at the settings before trusting the ranking, because it
#' then describes only the part of the box where the simulator runs.
#'
#' @returns An `apsim_manifest` with `inferential_target = "sensitivity"` whose
#'   `params` holds one row per factor with the requested indices (the Sobol
#'   indices are `NA`, with a warning, when the output is the same in every run), or an
#'   [apsim_abstention()] when the simulator is unavailable.
#'
#' @examplesIf apsimR::apsim_available()
#' # Sensitivity analysis runs the simulator r(p + 1) times, so the example is
#' # wrapped in \dontrun{}; see the package vignette for a runnable walk-through.
#' \dontrun{
#' f <- apsim_example("Wheat")
#' if (!is.na(f)) {
#'   apsim_sensitivity(
#'     f, parm_paths = "[Fertilise at sowing].Script.Amount",
#'     lower = 0, upper = 250, output = "Yield", method = "morris",
#'     morris_r = 4L, seed = 1L)
#' }
#' }
#'
#' @export
apsim_sensitivity <- function(sim, parm_paths, lower, upper, output,
                              target = NULL,
                              method = c("morris", "sobol", "both"),
                              morris_r = 10L, morris_levels = 6L,
                              sobol_n = 100L, nboot = 100L,
                              report = NULL, max_fail_frac = 0.1,
                              seed = NULL) {
  method <- match.arg(method)
  max_fail_frac <- .apsim_fail_limit(max_fail_frac)
  parm_paths <- as.character(parm_paths)
  npar <- length(parm_paths)
  box <- .apsim_bounds(lower, upper, parm_paths)
  lower <- box$lower
  upper <- box$upper
  if (npar < 2L && method != "morris") {
    stop("the Sobol method needs at least two parameters in `parm_paths`.",
         call. = FALSE)
  }
  if (!is.null(seed)) {
    set.seed(as.integer(seed))
  }

  fm <- apsim_forward_model(sim, parm_paths, output = output, report = report)
  if (is_apsim_abstention(fm)) {
    return(fm)
  }
  scalar_model <- function(x) {
    obs <- fm(x)
    col <- target %||% colnames(obs)[[1L]]
    structure(as.numeric(obs[, col]), failures = attr(obs, "failures"))
  }

  stages <- list(
    morris = function() {
      .apsim_sa_morris(scalar_model, parm_paths, lower, upper, morris_r,
                       morris_levels)
    },
    sobol = function() {
      .apsim_sa_sobol(scalar_model, parm_paths, lower, upper, sobol_n, nboot)
    })
  done <- list()
  for (stage in if (method == "both") c("morris", "sobol") else method) {
    res <- .apsim_or_abstain(stages[[stage]](), "apsim_sensitivity")
    if (is_apsim_abstention(res)) {
      return(res)
    }
    block <- if (stage == "morris") "trajectories" else "base rows"
    if (is.null(res$indices)) {
      return(apsim_abstention(
        "run_failed",
        sprintf("only %d of %d %s had no failed run; at least half are needed",
                res$used, res$planned, block),
        scope = "apsim_sensitivity"))
    }
    judged <- .apsim_judge_failures(
      nrow(res$failed), res$runs, max_fail_frac, "APSIM runs",
      sprintf("%d of %d %s were used", res$used, res$planned, block),
      cause = res$cause, scope = "apsim_sensitivity")
    if (!is.null(judged)) {
      return(judged)
    }
    done[[stage]] <- res
  }
  params <- Reduce(function(a, b) merge(a, b, by = "parameter", sort = FALSE),
                   lapply(done, `[[`, "indices"))
  failed <- do.call(rbind, unname(lapply(done, `[[`, "failed")))

  apsim_manifest(
    "sensitivity", paste0("apsim:sensitivity:", method), params = params,
    metadata = c(
      list(method = method, target = target,
           n_runs = sum(vapply(done, `[[`, integer(1L), "runs")),
           n_failures = nrow(failed), failed = failed, parm_paths = parm_paths),
      if (!is.null(done$morris)) list(n_trajectories = done$morris$used),
      if (!is.null(done$sobol)) list(n_base = done$sobol$used)),
    seed = if (is.null(seed)) NA_integer_ else as.integer(seed))
}

# --- failed runs ---------------------------------------------------------------

#' Find the blocks of a design that have no failed run
#'
#' @param y Numeric output, one value per run, not finite where the run failed.
#' @param x The design, one row per run.
#' @param block Integer block (trajectory or base row) of each run.
#' @returns A list: `keep` (logical per run), `used` and `planned` (numbers of
#'   blocks), `failed` (the settings that failed) and `cause`.
#' @noRd
#' @keywords internal
.apsim_complete_blocks <- function(y, x, block) {
  bad <- !is.finite(y)
  keep <- !block %in% block[bad]
  failed <- as.data.frame(x)[bad, , drop = FALSE]
  row.names(failed) <- NULL
  list(keep = keep, used = length(unique(block[keep])),
       planned = length(unique(block)), failed = failed,
       cause = stats::na.omit(attr(y, "failures")))
}

# Are enough complete blocks left to estimate from?
.apsim_enough_blocks <- function(found) {
  found$used >= max(2, found$planned / 2)
}

# --- Morris ------------------------------------------------------------------

#' Morris elementary-effect screening over the forward model
#' @noRd
#' @keywords internal
.apsim_sa_morris <- function(model, parm_paths, lower, upper, r, levels) {
  grid_jump <- max(1L, as.integer(levels) %/% 2L)
  mo <- sensitivity::morris(
    model = NULL, factors = parm_paths, r = as.integer(r),
    design = list(type = "oat", levels = as.integer(levels),
                  grid.jump = grid_jump),
    binf = lower, bsup = upper)
  y <- model(mo$X)
  runs <- nrow(mo$X)
  steps <- length(parm_paths) + 1L
  found <- .apsim_complete_blocks(y, mo$X, rep(seq_len(runs %/% steps),
                                              each = steps))
  indices <- if (.apsim_enough_blocks(found)) {
    mo$X <- mo$X[found$keep, , drop = FALSE]
    mo <- sensitivity::tell(mo, as.numeric(y)[found$keep])
    # with one factor, tell() returns the effects as a row
    ee <- matrix(as.numeric(mo$ee), ncol = length(parm_paths))
    data.frame(
      parameter = parm_paths,
      mu = colMeans(ee),
      mu_star = colMeans(abs(ee)),
      sigma = apply(ee, 2L, stats::sd),
      row.names = NULL, check.names = FALSE)
  }
  c(list(indices = indices, runs = runs), found)
}

# --- Sobol -------------------------------------------------------------------

#' Sobol-Jansen variance decomposition over the forward model
#' @noRd
#' @keywords internal
.apsim_sa_sobol <- function(model, parm_paths, lower, upper, n, nboot) {
  npar <- length(parm_paths)
  draw <- function() {
    u <- matrix(stats::runif(n * npar), nrow = n, ncol = npar)
    d <- sweep(sweep(u, 2L, upper - lower, `*`), 2L, lower, `+`)
    colnames(d) <- parm_paths
    as.data.frame(d)
  }
  so <- sensitivity::soboljansen(model = NULL, X1 = draw(), X2 = draw(),
                                 nboot = as.integer(nboot))
  y <- model(so$X)
  runs <- nrow(so$X)
  found <- .apsim_complete_blocks(y, so$X, rep(seq_len(n), times = runs %/% n))
  indices <- if (.apsim_enough_blocks(found)) {
    base <- found$keep[seq_len(n)]
    so$X1 <- so$X1[base, , drop = FALSE]
    so$X2 <- so$X2[base, , drop = FALSE]
    so$X <- so$X[found$keep, , drop = FALSE]
    y <- as.numeric(y)[found$keep]
    share <- if (min(y) == max(y)) {
      warning("the output did not change in any run, so its variance cannot be ",
              "divided among the parameters: `S` and `T` are NA.", call. = FALSE)
      list(S = NA_real_, T = NA_real_)
    } else {
      so <- sensitivity::tell(so, y)
      list(S = so$S[["original"]], T = so$T[["original"]])
    }
    data.frame(parameter = parm_paths, S = share$S, T = share$T,
               row.names = NULL, check.names = FALSE)
  }
  c(list(indices = indices, runs = runs), found)
}
