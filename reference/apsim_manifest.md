# The result of an apsimR analysis

[`apsim_predict()`](https://max578.github.io/apsimR/reference/apsim_predict.md),
[`apsim_estimate()`](https://max578.github.io/apsimR/reference/apsim_estimate.md),
[`apsim_calibrate()`](https://max578.github.io/apsimR/reference/apsim_calibrate.md),
[`apsim_sensitivity()`](https://max578.github.io/apsimR/reference/apsim_sensitivity.md)
and
[`apsim_validate()`](https://max578.github.io/apsimR/reference/apsim_validate.md)
all return this object. `params` holds the table of estimates (empty for
a prediction) and `outputs` the simulated values. The object also
records the APSIM version, the seed and a hash of its contents.

## Usage

``` r
apsim_manifest(
  inferential_target,
  method,
  params = data.frame(),
  outputs = NULL,
  metadata = list(),
  seed = NA_integer_
)
```

## Arguments

- inferential_target:

  Character: `"predictions"`, `"parameters"`, `"sensitivity"`,
  `"emulator"` or `"validation"`.

- method:

  Character method tag, for example `"apsim:predict"`.

- params:

  A `data.frame` of fitted parameters (default empty).

- outputs:

  The simulated report (`data.frame`) or `NULL`.

- metadata:

  A named list of further details, such as the settings used.

- seed:

  Integer RNG seed (`NA` when none).

## Value

An `apsim_manifest` S7 object.

## Examples

``` r
m <- apsim_manifest("parameters", "apsim:estimate:mitscherlich",
                    params = data.frame(ymax = 4.2, rate = 0.018, y0 = 1.1))
m@inferential_target
#> [1] "parameters"
```
