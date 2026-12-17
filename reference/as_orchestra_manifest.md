# Convert an apsimR result to the common result format

Turns the result of any apsimR analysis into an
[`orchestra_manifest()`](https://max578.github.io/apsimR/reference/orchestra_manifest.md),
which the other packages of the Crop Analytics Orchestra read, for
example decideR. A sensitivity analysis is stored as a result about
parameters; an emulator or a validation as a result about predictions,
with the validation grade in `summary`. The observations and weights of
a calibration are kept. The `metadata` records which apsimR result it
came from and the APSIM version.

## Usage

``` r
as_orchestra_manifest(x, ...)
```

## Arguments

- x:

  An
  [`apsim_manifest()`](https://max578.github.io/apsimR/reference/apsim_manifest.md)
  object.

- ...:

  Method-specific arguments. The
  [`apsim_manifest()`](https://max578.github.io/apsimR/reference/apsim_manifest.md)
  method accepts `run_id`, an optional name for the run. By default the
  name is made from the contents, so two identical results get the same
  one.

## Value

An `orchestra_manifest` S7 object.

## See also

[`verify_manifest()`](https://max578.github.io/apsimR/reference/verify_manifest.md),
[`as_pesto_manifest()`](https://max578.github.io/apsimR/reference/as_pesto_manifest.md)

## Examples

``` r
m <- apsim_manifest("validation", "apsim:validate",
                    params = data.frame(nse = 0.82, rmse = 0.31),
                    outputs = data.frame(observed = c(2, 3.6),
                                         predicted = c(2.1, 3.4)),
                    metadata = list(verdict = "good"))
as_orchestra_manifest(m)
#> <orchestra_manifest>
#>   schema:   2.0.0-draft
#>   emitter:  apsimR 0.3.2.9000
#>   target:   predictions
#>   method:   apsim:validate
#>   run_id:   apsimR-e8e144740c91
#>   verdict:  good
#>   outputs:  2 rows x 2 cols
#>   hash:     sha256:e8e144740c91b43cf026fd29bccf6c7cef0915fa9d31c97d1551814429efedde
```
