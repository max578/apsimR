# The common result format of the Crop Analytics Orchestra

apsimR is one of a set of R packages, the Crop Analytics Orchestra, that
pass results to each other in one format, the `orchestra_manifest`. It
holds the estimates or predictions, the method, the seed, the package
that produced them and a hash of the contents. Build one with
[`as_orchestra_manifest()`](https://max578.github.io/apsimR/reference/as_orchestra_manifest.md);
there is no need to call this constructor.

## Value

An S7 object of class `orchestra_manifest`.

## See also

[`as_orchestra_manifest()`](https://max578.github.io/apsimR/reference/as_orchestra_manifest.md),
[`verify_manifest()`](https://max578.github.io/apsimR/reference/verify_manifest.md)
