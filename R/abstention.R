# abstention.R -- the result of a function that could not run the simulator.

#' The result when APSIM could not be run
#'
#' Functions that need APSIM return this object when it is not installed or a run
#' fails. It says why, and a script can test for it with [is_apsim_abstention()]
#' instead of catching an error.
#'
#' @param reason Character scalar reason code. One of `"runtime_unavailable"`
#'   (APSIM, its .NET runtime or a package that the call needs was not found),
#'   `"run_failed"` (runs did not complete, or too many of them failed),
#'   `"no_output"` (the run wrote no output file), or `"feature_unsupported"` (the
#'   call cannot be answered with what is installed or with this kind of result).
#' @param detail Character scalar human-readable detail, or `NA`.
#' @param scope Character scalar naming what was refused (default `"call"`).
#'
#' @returns An object of class `"apsim_abstention"`: a list with `reason`,
#'   `detail`, `scope` and `abstained = TRUE`.
#'
#' @examples
#' a <- apsim_abstention("runtime_unavailable", "no Models executable found")
#' is_apsim_abstention(a)
#'
#' @export
apsim_abstention <- function(reason, detail = NA_character_, scope = "call") {
  stopifnot(is.character(reason), length(reason) == 1L, nzchar(reason))
  structure(
    list(reason = reason, detail = as.character(detail),
         scope = as.character(scope), abstained = TRUE),
    class = "apsim_abstention")
}

#' Is an object an apsimR abstention?
#'
#' @param x Any object.
#' @returns A single logical: `TRUE` when `x` is an `apsim_abstention`.
#' @examples
#' is_apsim_abstention(apsim_abstention("run_failed"))
#' is_apsim_abstention(42)
#' @export
is_apsim_abstention <- function(x) {
  inherits(x, "apsim_abstention")
}

#' @export
print.apsim_abstention <- function(x, ...) {
  cat("<apsim_abstention>\n")
  cat(sprintf("  scope:  %s\n", x$scope))
  cat(sprintf("  reason: %s\n", x$reason))
  if (!is.na(x$detail) && nzchar(x$detail)) {
    cat(sprintf("  detail: %s\n", x$detail))
  }
  invisible(x)
}
