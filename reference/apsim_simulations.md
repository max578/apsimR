# List the simulation names in an `apsim_sim`

Returns the names of the simulations in the file. Needs no simulator.

## Usage

``` r
apsim_simulations(x)
```

## Arguments

- x:

  An `apsim_sim` object.

## Value

A character vector of simulation names (possibly empty).

## Examples

``` r
if (FALSE) { # apsimR::apsim_available()
f <- apsim_example("Wheat")
if (!is.na(f)) apsim_simulations(apsim_sim(f))
}
```
