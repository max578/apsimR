# The version of the optional package PESTO that apsimR accepts.
#
# `Suggests: PESTO (>= x)` in DESCRIPTION does not stop an older installed PESTO
# from being used: `requireNamespace()` takes any version. Versions before 0.13.0
# could return a wrong posterior without a warning, so apsimR checks for itself.

# Must equal the minimum in DESCRIPTION; a test compares the two.
.PESTO_MIN <- "0.13.0"

# Version of the installed PESTO, or NULL when there is none.
.apsim_pesto_version <- function() {
  if (!requireNamespace("PESTO", quietly = TRUE)) {
    return(NULL)
  }
  package_version(getNamespaceVersion("PESTO"))
}

# NULL when PESTO can be used, else what is missing, to follow a subject.
.apsim_pesto_problem <- function() {
  have <- .apsim_pesto_version()
  if (!is.null(have) && have >= .PESTO_MIN) {
    return(NULL)
  }
  paste0("needs PESTO ", .PESTO_MIN, " or later, and ",
         if (is.null(have)) "it is not installed" else
           paste("version", have, "is installed"))
}
