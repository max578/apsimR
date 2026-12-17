# Start an APSIM server for one simulation file

Starts the server that comes with APSIM, which loads the file once and
can then run it many times, also with changed parameters. The other
functions of apsimR do not use it. Returns an
[`apsim_abstention()`](https://max578.github.io/apsimR/reference/apsim_abstention.md)
when the server is not found.

## Usage

``` r
apsim_server(sim, port = NULL, timeout = 30)
```

## Arguments

- sim:

  An `apsim_sim` object or a path to an `.apsimx` file.

- port:

  Integer loopback port, or `NULL` (default) to pick a free one.

- timeout:

  Numeric seconds to wait for the server to accept a connection (default
  30).

## Value

An `apsim_server` handle (a classed environment), or an
`apsim_abstention`.

## Details

Always close the handle with
[`close()`](https://rdrr.io/r/base/connections.html) to stop the server
process.

The server is part of APSIM. The one shipped with APSIM 2026.5 cannot
run the usual simulation files;
[`apsim_run()`](https://max578.github.io/apsimR/reference/apsim_run.md)
then returns an abstention that says so. Use
[`apsim_predict()`](https://max578.github.io/apsimR/reference/apsim_predict.md)
or
[`apsim_forward_model()`](https://max578.github.io/apsimR/reference/apsim_forward_model.md)
instead.

## Examples

``` r
# \donttest{
f <- apsim_example("Wheat")
if (!is.na(f) && apsim_available()) {
  srv <- apsim_server(f)
  if (!is_apsim_abstention(srv)) {
    apsim_run(srv)
    close(srv)
  }
}
# }
```
