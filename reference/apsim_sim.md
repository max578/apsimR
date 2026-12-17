# Read a simulation file (`.apsimx`)

Reads an `.apsimx` file into an object that holds its path, its model
tree and the version of the installed APSIM. Needs no simulator.

## Usage

``` r
apsim_sim(file)
```

## Arguments

- file:

  Character path to an `.apsimx` file.

## Value

An `apsim_sim` S7 object.

## Examples

``` r
if (FALSE) { # apsimR::apsim_available()
f <- apsim_example("Wheat")
if (!is.na(f)) {
  sim <- apsim_sim(f)
  apsim_simulations(sim)
}
}
```
