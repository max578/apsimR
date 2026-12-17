# failures.R -- what a verb does when some of its simulator runs fail.
#
# A design of many runs rarely fails as a whole: a few parameter settings crash
# the simulator or leave it without output. The verbs never fill such a run with
# an invented value. They leave it out, warn with the count, record the settings
# that failed, and abstain when more than `max_fail_frac` of the runs are lost.

#' Validate the largest share of failed runs a verb accepts
#' @noRd
#' @keywords internal
.apsim_fail_limit <- function(max_fail_frac) {
  if (!is.numeric(max_fail_frac) || length(max_fail_frac) != 1L ||
      is.na(max_fail_frac) || max_fail_frac < 0 || max_fail_frac > 1) {
    stop("`max_fail_frac` must be a single number between 0 and 1.",
         call. = FALSE)
  }
  as.numeric(max_fail_frac)
}

#' Warn about failed runs, or abstain when there are too many
#'
#' @param n_failed,n_runs Number of failed runs (or units) and of all runs.
#' @param max_fail_frac Largest share of failures accepted.
#' @param what Character: what was lost, in the plural ("APSIM runs").
#' @param so Character: what the verb did about it, for the warning.
#' @param cause Character or `NULL`: the simulator's message for the first one.
#' @param scope Character name of the calling verb.
#' @returns `NULL` (after a warning if anything failed), or an
#'   [apsim_abstention()].
#' @noRd
#' @keywords internal
.apsim_judge_failures <- function(n_failed, n_runs, max_fail_frac, what, so,
                                  cause = NULL, scope = "call") {
  if (n_failed == 0L) {
    return(NULL)
  }
  count <- sprintf("%d of %d %s failed", n_failed, n_runs, what)
  first <- if (length(cause)) paste0(" First failure: ", cause[[1L]]) else ""
  if (n_failed / n_runs > max_fail_frac) {
    return(apsim_abstention(
      "run_failed",
      sprintf("%s, more than the accepted share of %s%% (`max_fail_frac`).%s",
              count, format(100 * max_fail_frac), first),
      scope = scope))
  }
  warning(sprintf("%s; %s.%s", count, so, first), call. = FALSE)
  NULL
}

#' The simulator's own message, taken from a failed run's output
#'
#' .NET prints the message first and then a long stack trace, so the last lines
#' of the output seldom say what went wrong.
#'
#' @param out Character vector of output lines.
#' @returns A single string.
#' @noRd
#' @keywords internal
.apsim_failure_detail <- function(out) {
  out <- trimws(out)
  cause <- grep("Exception: .", out, value = TRUE)
  if (!length(cause)) {
    return(paste(utils::tail(out[nzchar(out)], 3L), collapse = " | "))
  }
  cause <- unique(sub("^(--->)? *[A-Za-z0-9_.]+Exception: ", "", cause))
  paste(utils::head(cause, 3L), collapse = " | ")
}

#' Turn the error "every run failed" into an abstention
#' @param expr A call that evaluates a forward model.
#' @param scope Character name of the calling verb.
#' @noRd
#' @keywords internal
.apsim_or_abstain <- function(expr, scope) {
  tryCatch(expr, apsimR_all_runs_failed = function(e) {
    apsim_abstention("run_failed", conditionMessage(e), scope = scope)
  })
}

#' A run that failed, with the reason
#' @noRd
#' @keywords internal
.apsim_failed_run <- function(detail = NA_character_) {
  structure(list(detail = detail), class = "apsim_failed_run")
}
