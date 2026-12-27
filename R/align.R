# align.R -- pair the values a caller gives with what they belong to.
#
# Bounds belong to parameters; weights and standard deviations to observations;
# observations to outputs. Where names are given they decide, and a name that
# matches nothing stops the call. Position is used only for values without names,
# and then their number must be right: nothing is recycled except one value.

#' Read a vector as numbers
#'
#' A factor or character vector is read by its labels; `as.numeric()` would turn
#' a factor into its internal codes.
#'
#' @param x An atomic vector.
#' @param what Character: the argument, for the message.
#' @returns A numeric vector with the names of `x`.
#' @noRd
#' @keywords internal
.apsim_numbers <- function(x, what) {
  if (!is.factor(x) && !is.character(x)) {
    return(stats::setNames(as.numeric(x), names(x)))
  }
  text <- trimws(as.character(x))
  text[text %in% c("", "NA")] <- NA_character_
  value <- suppressWarnings(as.numeric(text))
  bad <- unique(text[is.na(value) & !is.na(text) & text != "NaN"])
  if (length(bad)) {
    stop("`", what, "` holds text that is not a number: ",
         paste(utils::head(bad, 5L), collapse = ", "), ".", call. = FALSE)
  }
  stats::setNames(value, names(x))
}

#' Where each wanted name is among the given ones
#'
#' @param given,wanted Character vectors of names.
#' @param what,to Character: the argument that holds `given`, and what `wanted`
#'   are, for the message.
#' @returns An integer index into `given`, in the order of `wanted`.
#' @noRd
#' @keywords internal
.apsim_match_names <- function(given, wanted, what, to) {
  if (identical(given, wanted)) {
    return(seq_along(wanted))
  }
  if (anyNA(given) || any(!nzchar(given)) || anyDuplicated(given)) {
    stop("`", what, "` needs a name for every value or for none, each used ",
         "once.", call. = FALSE)
  }
  unknown <- setdiff(given, wanted)
  absent <- setdiff(wanted, given)
  if (length(unknown) || length(absent)) {
    stop("the names of `", what, "` must be those of `", to, "`",
         if (length(unknown)) {
           paste0("; no match for ", paste(unknown, collapse = ", "))
         },
         if (length(absent)) {
           paste0("; missing: ", paste(absent, collapse = ", "))
         }, ".", call. = FALSE)
  }
  match(wanted, given)
}

#' Align one value per name
#'
#' @param x A vector: one value without a name, one per name in the same order,
#'   or named.
#' @param wanted Character vector of names to align to.
#' @inheritParams .apsim_match_names
#' @returns An unnamed numeric vector as long as `wanted`.
#' @noRd
#' @keywords internal
.apsim_align_values <- function(x, wanted, what, to) {
  x <- .apsim_numbers(x, what)
  if (!is.null(names(x))) {
    return(unname(x[.apsim_match_names(names(x), wanted, what, to)]))
  }
  if (length(x) == 1L) {
    return(rep(x, length(wanted)))
  }
  if (length(x) != length(wanted)) {
    stop(sprintf(
      "`%s` must be one value or a vector aligned to `%s`: %d value(s) for %d.",
      what, to, length(x), length(wanted)), call. = FALSE)
  }
  x
}

#' The output column a verb analyses
#'
#' @param obs The matrix a forward model returned.
#' @param target The caller's `target`, or `NULL` for the first column.
#' @returns A column number, or its name when the outputs have names.
#' @noRd
#' @keywords internal
.apsim_target_col <- function(obs, target) {
  have <- colnames(obs)
  if (is.null(target)) {
    return(if (is.null(have)) 1L else have[[1L]])
  }
  if (length(target) != 1L || !target %in% have) {
    stop("`target` must be one of the outputs: ",
         if (is.null(have)) "`output` gives them no names" else
           paste(have, collapse = ", "), ".", call. = FALSE)
  }
  as.character(target)
}

#' Check the box of parameter bounds
#' @returns A list with `lower` and `upper`, aligned to `parm_paths`.
#' @noRd
#' @keywords internal
.apsim_bounds <- function(lower, upper, parm_paths) {
  lower <- .apsim_align_values(lower, parm_paths, "lower", "parm_paths")
  upper <- .apsim_align_values(upper, parm_paths, "upper", "parm_paths")
  if (any(!is.finite(c(lower, upper)))) {
    stop("`lower` and `upper` must be finite.", call. = FALSE)
  }
  if (any(upper <= lower)) {
    stop("`upper` must exceed `lower` elementwise.", call. = FALSE)
  }
  list(lower = lower, upper = upper)
}
