# Choose the parameter settings to run

Returns a matrix of settings between `lower` and `upper`. A Latin
hypercube (the default) covers the range of each parameter evenly with
`n` points, and is the usual choice for an emulator. A grid runs every
combination of `n` values per parameter. Random settings are drawn
independently.

## Usage

``` r
apsim_design(
  parm_paths,
  lower,
  upper,
  n = 20L,
  method = c("lhs", "grid", "random"),
  seed = NULL
)
```

## Arguments

- parm_paths:

  Character vector of APSIM node paths (the design columns).

- lower, upper:

  Numeric bounds: one value for all parameters, one per parameter in the
  order of `parm_paths`, or a vector named by `parm_paths`.

- n:

  Integer. For `method = "lhs"` / `"random"`, the number of points; for
  `method = "grid"`, the number of points per dimension (so the design
  has `n ^ length(parm_paths)` rows).

- method:

  Character: `"lhs"` (default), `"grid"` or `"random"`.

- seed:

  Optional integer RNG seed for the stochastic methods.

## Value

A numeric matrix with `length(parm_paths)` named columns, one row per
design point.

## Examples

``` r
d <- apsim_design(c("[Sow].Script.Population", "[Fertilise].Amount"),
                  lower = c(50, 0), upper = c(200, 200), n = 8, seed = 1L)
dim(d)
#> [1] 8 2
```
