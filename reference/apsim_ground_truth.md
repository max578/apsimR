# Simulate data in which the true treatment effect is known

Runs every unit twice, with the control and with the treated value of
`treatment`. It then decides which units count as treated (`W = 1`) and
keeps only that outcome (`Y`) of each, as in a real study. The true
effect of every unit is recorded as well. Each unit is one row of
`units`, whose columns are APSIM node paths, such as sowing density;
they make the units differ, and one of them can drive who is treated.
Use the result to test a method of causal inference: give it the
observed `(covariates, W, Y)` and compare its estimate with the recorded
average treatment effect. Such a study is known as an observing system
simulation experiment (OSSE).

## Usage

``` r
apsim_ground_truth(
  sim,
  treatment,
  control,
  treated,
  units,
  output,
  target = NULL,
  assignment = c("random", "confounded"),
  prob = 0.5,
  confounder = NULL,
  confound_strength = 1,
  report = NULL,
  max_fail_frac = 0.1,
  seed = NULL
)
```

## Arguments

- sim:

  An `apsim_sim` object or a path to an `.apsimx` file.

- treatment:

  Character APSIM node path of the value that differs between treated
  and control units.

- control, treated:

  The one value of `treatment` under control (`W = 0`), and the one
  under treatment (`W = 1`).

- units:

  A `data.frame` whose columns are APSIM node paths and whose rows are
  the units. At least one column.

- output:

  A `function(report) -> named numeric` or report column name(s)
  identifying the outcome (see
  [`apsim_forward_model()`](https://max578.github.io/apsimR/reference/apsim_forward_model.md)).

- target:

  Character naming the outcome column when `output` yields several;
  defaults to the first.

- assignment:

  Character: `"random"` (treatment independent of covariates – no
  confounding) or `"confounded"` (treatment probability driven by a
  covariate that also affects the outcome).

- prob:

  Numeric treatment probability for `assignment = "random"`.

- confounder:

  Character naming the `units` column that drives assignment when
  `assignment = "confounded"`.

- confound_strength:

  Numeric logistic coefficient on the standardised confounder (larger
  means stronger confounding).

- report:

  Character report-table name, or `NULL` for the first report.

- max_fail_frac:

  Numeric in `[0, 1]`: the largest share of units that may be lost to
  failed simulator runs. With fewer the units are left out, with a
  warning; with more, the function abstains.

- seed:

  Optional integer RNG seed (assignment reproducibility).

## Value

An `apsim_ground_truth_result`, or an
[`apsim_abstention()`](https://max578.github.io/apsimR/reference/apsim_abstention.md)
when the simulator is unavailable.

## Failed runs

A run fails when the simulator stops, or its output is missing or not
finite. Failed runs are never filled in. A unit needs both of its runs;
one that lost either is left out and listed in the `failed` property.
The recorded average effect is then the truth for the units that remain.

## Examples

``` r
if (FALSE) { # apsimR::apsim_available()
# Units differ in sowing population and get one of two nitrogen rates,
# with treatment confounded by population. Runs the simulator twice per unit.
if (FALSE) { # \dontrun{
f <- apsim_example("Wheat")
units <- data.frame(`[Sow using a variable rule].Script.Population` = c(80, 120,
  160, 200), check.names = FALSE)
apsim_ground_truth(
  f, treatment = "[Fertilise at sowing].Script.Amount",
  control = 0, treated = 150, units = units, output = "Yield",
  assignment = "confounded",
  confounder = "[Sow using a variable rule].Script.Population", seed = 1L)
} # }
}
```
