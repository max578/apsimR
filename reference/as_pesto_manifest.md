# Convert a calibration to a PESTO result

Converts the result of
[`apsim_calibrate()`](https://max578.github.io/apsimR/reference/apsim_calibrate.md)
with `backend = "ies"` to the `pesto_ensemble_manifest` of the PESTO
package, so that PESTO's own functions can work on it. Such a result
holds an ensemble of parameter sets and, row by row, the output
simulated with each, which is what PESTO needs. Other apsimR results
have no such ensemble; for them the function returns an
[`apsim_abstention()`](https://max578.github.io/apsimR/reference/apsim_abstention.md),
and
[`as_orchestra_manifest()`](https://max578.github.io/apsimR/reference/as_orchestra_manifest.md)
is the way to pass them on.

## Usage

``` r
as_pesto_manifest(x)
```

## Arguments

- x:

  An `apsim_manifest` object.

## Value

A
[`PESTO::pesto_ensemble_manifest`](https://max578.github.io/PESTO/reference/pesto_ensemble_manifest.html),
or an `apsim_abstention` with reason `"runtime_unavailable"` (PESTO
0.13.0 or later is not installed) or `"feature_unsupported"` (the result
has no ensemble).

## See also

[`as_orchestra_manifest()`](https://max578.github.io/apsimR/reference/as_orchestra_manifest.md)

## Examples

``` r
# A prediction has no ensemble, so this returns an abstention.
as_pesto_manifest(apsim_manifest("predictions", "apsim:predict",
                                 outputs = data.frame(Yield = 3.8)))
#> <apsim_abstention>
#>   scope:  as_pesto_manifest
#>   reason: feature_unsupported
#>   detail: method 'apsim:predict' is not an ensemble inversion, so it has no counterpart in PESTO's method enum (ies_callback, ies_filter, ies_pst, mda, surrogate); use as_orchestra_manifest() for the general contract
```
