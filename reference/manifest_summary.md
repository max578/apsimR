# Summary of a result in one word and a few numbers

Some results, such as a validation grade, are a verdict and not a table
of estimates. This builds the `summary` part of an `orchestra_manifest`
for them: the verdict, whether one was given at all, and the numbers
behind it.

## Usage

``` r
manifest_summary(
  headline,
  abstained = FALSE,
  metrics = list(),
  abstain_reason = NA_character_
)
```

## Arguments

- headline:

  Character scalar: the verdict, for example `"good"`.

- abstained:

  Logical scalar: was no verdict given?

- metrics:

  Named list of supporting numbers.

- abstain_reason:

  Character scalar reason when `abstained` is `TRUE`.

## Value

A `manifest_summary` list.

## Examples

``` r
manifest_summary("good", metrics = list(nse = 0.82))
#> $headline
#> [1] "good"
#> 
#> $abstained
#> [1] FALSE
#> 
#> $abstain_reason
#> [1] NA
#> 
#> $metrics
#> $metrics$nse
#> [1] 0.82
#> 
#> 
#> attr(,"class")
#> [1] "manifest_summary"
```
