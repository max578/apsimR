# Fit a response curve to simulated output

Runs the file and fits a curve of the output `y` on the input `x`. The
file must vary `x` itself, for example as a factorial over nitrogen
rates. The default curve levels off as `x` increases. Rows with a
missing value are left out, with a warning.

## Usage

``` r
apsim_estimate(
  sim,
  x,
  y,
  response = c("mitscherlich", "linear"),
  report = NULL
)
```

## Arguments

- sim:

  An `apsim_sim` object or a path to an `.apsimx` file.

- x:

  Character name of the input column in the report.

- y:

  Character name of the outcome column in the report.

- response:

  Character: `"mitscherlich"` (default, a curve that levels off) or
  `"linear"`.

- report:

  Character report-table name, or `NULL` for the first report.

## Value

An `apsim_manifest` with `inferential_target = "parameters"`, or an
`apsim_abstention`.

## Examples

``` r
if (FALSE) { # apsimR::apsim_available()
f <- apsim_example("Wheat")
if (!is.na(f)) {
  # apsim_estimate(f, x = "Nitrogen", y = "Yield")
  apsim_available()
}
}
```
