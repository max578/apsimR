# Run a simulation file and return its report

Runs all simulations in the file, factorials included, on all cores
unless `cpu` limits them. APSIM works on a copy, so your file does not
change.

## Usage

``` r
apsim_predict(sim, report = NULL, simulations = NULL, cpu = NULL)
```

## Arguments

- sim:

  An `apsim_sim` object or a path to an `.apsimx` file.

- report:

  Character report-table name, or `NULL` for the first report.

- simulations:

  Optional regular expression selecting simulations to run
  (`--simulation-names`).

- cpu:

  Optional integer thread cap; `NULL` uses all cores.

## Value

An `apsim_manifest` with `inferential_target = "predictions"` carrying
the simulated report in `outputs`, or an `apsim_abstention`.

## Examples

``` r
if (FALSE) { # apsimR::apsim_available()
# Running APSIM over a real simulation file takes several seconds, so the
# call is wrapped in \donttest{}; it runs under R CMD check --run-donttest.
f <- apsim_example("Wheat")
# \donttest{
if (!is.na(f)) {
  m <- apsim_predict(f)
  m@inferential_target
}
# }
}
```
