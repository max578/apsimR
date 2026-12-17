# The result when APSIM could not be run

Functions that need APSIM return this object when it is not installed or
a run fails. It says why, and a script can test for it with
[`is_apsim_abstention()`](https://max578.github.io/apsimR/reference/is_apsim_abstention.md)
instead of catching an error.

## Usage

``` r
apsim_abstention(reason, detail = NA_character_, scope = "call")
```

## Arguments

- reason:

  Character scalar reason code. One of `"runtime_unavailable"` (APSIM,
  its .NET runtime or a package that the call needs was not found),
  `"run_failed"` (runs did not complete, or too many of them failed),
  `"no_output"` (the run wrote no output file), or
  `"feature_unsupported"` (the call cannot be answered with what is
  installed or with this kind of result).

- detail:

  Character scalar human-readable detail, or `NA`.

- scope:

  Character scalar naming what was refused (default `"call"`).

## Value

An object of class `"apsim_abstention"`: a list with `reason`, `detail`,
`scope` and `abstained = TRUE`.

## Examples

``` r
a <- apsim_abstention("runtime_unavailable", "no Models executable found")
is_apsim_abstention(a)
#> [1] TRUE
```
