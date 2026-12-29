# Build an APSIM forward model

Returns a function that runs APSIM for each row of a matrix of parameter
values: `function(theta) -> obs`, where `theta` is an `nreal x npar`
numeric matrix (one row per parameter realisation) and `obs` is an
`nreal x nobs` numeric matrix. Each row is one APSIM run with those
values; failed runs become `NA` rows, and the result then has an
attribute `"failures"` with the reason of each, named by its row.
Columns of `theta` with names are paired with `parm_paths` by name, and
a name that matches nothing is an error; without names, or with the
names `par1`, `par2`, ... that PESTO gives to an ensemble without names,
they are paired by position. `theta` may also be a character matrix, for
values such as dates.
[`apsim_calibrate()`](https://max578.github.io/apsimR/reference/apsim_calibrate.md),
[`apsim_sensitivity()`](https://max578.github.io/apsimR/reference/apsim_sensitivity.md)
and
[`apsim_emulate()`](https://max578.github.io/apsimR/reference/apsim_emulate.md)
use this function, and you can give the result to
[`PESTO::pesto_ies_callback()`](https://max578.github.io/PESTO/reference/pesto_ies_callback.html).

## Usage

``` r
apsim_forward_model(
  sim,
  parm_paths,
  output,
  report = NULL,
  checkpoint = "Current",
  reduce = function(x) x[[length(x)]],
  cores = 1L
)
```

## Arguments

- sim:

  An `apsim_sim` object or a path to an `.apsimx` file.

- parm_paths:

  Character vector of APSIM node paths to vary, for example
  `c("[Sow].Script.Population", "[Wheat].Phenology.MinimumLeafNumber")`.

- output:

  Either a `function(report) -> named numeric` reducing a run's report
  to its observation vector, or a character vector of report column
  names (reduced by `reduce`). The function must return the same names
  in every run. Column names need a report of one simulation; for a file
  that holds several, give a function or your own `reduce`.

- report:

  Character report-table name, or `NULL` for the first report.

- checkpoint:

  Character checkpoint name (default `"Current"`).

- reduce:

  When `output` names columns, the `function(numeric) -> numeric(1)`
  reducing each column (default takes the final value).

- cores:

  Number of APSIM runs at the same time (default `1L`). The rows of the
  result keep the order of `theta`. On Windows the runs are always one
  by one.

## Value

A function of one argument `theta` (an `nreal x npar` matrix or a
length-`npar` vector) returning an `nreal x nobs` numeric matrix, or an
[`apsim_abstention()`](https://max578.github.io/apsimR/reference/apsim_abstention.md)
when the simulator is unavailable.

## Examples

``` r
if (FALSE) { # apsimR::apsim_available()
f <- apsim_example("Wheat")
# \donttest{
if (!is.na(f)) {
  fm <- apsim_forward_model(f, "[Clock].End", output = "Wheat.AboveGround.Wt")
  if (!is_apsim_abstention(fm)) fm(matrix("1991-04-30", 1L, 1L))
}
# }
}
```
