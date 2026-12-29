# Calibrate APSIM parameters against observations

Finds the parameter values, between `lower` and `upper`, at which
APSIM's output is closest to the observations. The `ies` backend
(default when PESTO is installed) returns an ensemble of parameter sets,
whose spread shows how uncertain the estimate is. The `optim` backend
returns one estimate by least squares. Several observations are fitted
together: pass a named `observed` vector and, optionally, `obs_sd` or
`weights` for each.

## Usage

``` r
apsim_calibrate(
  sim,
  parm_paths,
  lower,
  upper,
  observed,
  output,
  obs_sd = NULL,
  weights = NULL,
  backend = c("auto", "ies", "optim"),
  n_real = 50L,
  noptmax = 4L,
  inflation = 0,
  max_runs = 200L,
  report = NULL,
  max_fail_frac = 0.1,
  seed = NULL
)
```

## Arguments

- sim:

  An `apsim_sim` object or a path to an `.apsimx` file.

- parm_paths:

  Character vector of APSIM node paths to estimate.

- lower, upper:

  Numeric bounds: one value for all parameters, one per parameter in the
  order of `parm_paths`, or a vector named by `parm_paths`.

- observed:

  Named numeric vector of observed target values. Each name must be one
  that `output` produces; one that is not stops the calibration. Missing
  values are left out, with their `obs_sd` and `weights`.

- output:

  Either a `function(report) -> named numeric` reducing a run's report
  to the comparable observations, or a character vector of report column
  names (see
  [`apsim_forward_model()`](https://max578.github.io/apsimR/reference/apsim_forward_model.md)).

- obs_sd:

  Numeric observation standard deviation(s): one value for all, one per
  observation in the order of `observed`, or a vector with its names.
  The default is ten percent of each `|observed|`. An observed zero has
  no such default, so give `obs_sd` then. Give it for a value close to
  zero as well: ten percent of it is so small that this one observation
  decides the fit.

- weights:

  Optional misfit weights for the `optim` backend, given in the same
  ways as `obs_sd`: zero or more, and not all zero. The default is
  `1 / obs_sd^2`. The `ies` backend weights by `1 / obs_sd` and stops if
  `weights` is given, also when `"auto"` chose it.

- backend:

  Character: `"auto"` (default – `ies` if `PESTO` is installed, else
  `optim`), `"ies"`, or `"optim"`. `ies` needs `PESTO` 0.13.0 or later
  and abstains with an older one.

- n_real:

  Integer ensemble size for the `ies` backend.

- noptmax:

  Integer number of ensemble-smoother iterations (`ies`).

- inflation:

  Numeric in `[0, 1]`: how much of the ensemble's spread the `ies`
  backend restores after each iteration. The default `0` restores none.
  With fewer parameters than realisations a positive value makes the
  posterior too wide: `0.8` made it 3 to 6 times too wide in linear
  tests with a known answer. Raise `n_real` instead, to at least 10 per
  parameter.

- max_runs:

  Integer: the largest number of simulator runs the `optim` backend may
  use. At the limit it stops, warns, and returns the best run so far.
  Each step needs `2 p + 1` runs for `p` parameters. The `ies` backend
  uses about `n_real * (noptmax + 1)` runs and ignores this limit.

- report:

  Character report-table name, or `NULL` for the first report.

- max_fail_frac:

  Numeric in `[0, 1]`: the largest share of the `n_real` parameter sets
  that may fail in the `ies` backend. With fewer it warns, and returns
  only the sets that ran every time; with more it abstains. The settings
  that failed are in `metadata$failed`.

- seed:

  Optional integer RNG seed (prior ensemble / reproducibility).

## Value

An `apsim_manifest` with `inferential_target = "parameters"` whose
`params` holds the point estimate (`optim`) or the posterior ensemble
(`ies`), or an
[`apsim_abstention()`](https://max578.github.io/apsimR/reference/apsim_abstention.md)
when the simulator (or, for `ies`, PESTO) is unavailable.

## Bounds in the `ies` backend

The smoother can move a parameter set out of the box. The simulator then
runs at the nearest point of the box, and that point is returned.
`metadata$n_at_bound` counts such sets for each parameter. You are
warned when they are more than half: the bound and not the data then
sets the estimate.

## How the `optim` backend searches

It starts at the centre of the box and works on parameters scaled to
`[0, 1]`, first with gradient steps of 1% of each range and then, from
the best point, with steps of 0.1%. The output of a simulator moves in
small jumps, and much smaller steps would measure those jumps instead of
the slope. No setting is run twice. The estimate is the best run. A
failed run is scored as a very poor fit, so that the search turns away
from it, and you are warned; `max_fail_frac` does not apply. If the
first run fails there is no result. The result's `metadata` gives
`n_runs`, `n_failures` and `stopped_at_limit`.

## Examples

``` r
if (FALSE) { # apsimR::apsim_available()
# A calibration runs the simulator many times, so the example is wrapped in
# \dontrun{}; see the package vignette for a runnable walk-through.
if (FALSE) { # \dontrun{
f <- apsim_example("Wheat")
if (!is.na(f)) {
  apsim_calibrate(
    f, parm_paths = "[Fertilise at sowing].Script.Amount",
    lower = 0, upper = 250, observed = c(Yield = 2200), output = "Yield",
    backend = "optim", seed = 1L)
}
} # }
}
```
