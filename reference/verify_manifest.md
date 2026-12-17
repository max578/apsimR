# Check that a result has not been changed

Computes the hash of an `orchestra_manifest` again and compares it with
the one stored in it. They differ when the contents were changed after
the object was made.

## Usage

``` r
verify_manifest(m)
```

## Arguments

- m:

  An `orchestra_manifest` object.

## Value

A list with a logical `ok` and a human-readable `message`.

## See also

[`as_orchestra_manifest()`](https://max578.github.io/apsimR/reference/as_orchestra_manifest.md)

## Examples

``` r
m <- apsim_manifest("predictions", "apsim:predict",
                    outputs = data.frame(Yield = c(3.8, 4.1)))
verify_manifest(as_orchestra_manifest(m))
#> $ok
#> [1] TRUE
#> 
#> $message
#> [1] "data_hash verified"
#> 
```
