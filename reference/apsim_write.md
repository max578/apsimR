# Write an `apsim_sim` back to an `.apsimx` file

Writes a file with the same content as the one read. Needs no simulator.
Names of other files, such as weather data, are written as they are:
when they are relative, write to the folder of the original, or APSIM
will not find them.

## Usage

``` r
apsim_write(x, path = tempfile(fileext = ".apsimx"))
```

## Arguments

- x:

  An `apsim_sim` object.

- path:

  Character output path. Defaults to a new temporary `.apsimx`.

## Value

Invisibly, the output path.

## Examples

``` r
if (FALSE) { # apsimR::apsim_available()
f <- apsim_example("Wheat")
if (!is.na(f)) apsim_write(apsim_sim(f), tempfile(fileext = ".apsimx"))
}
```
