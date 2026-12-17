# Read a report from an APSIM DataStore

Returns one report table, with the name of the simulation on each row.

## Usage

``` r
apsim_read(db, report = NULL, checkpoint = "Current")
```

## Arguments

- db:

  Character path to a `.db` DataStore.

- report:

  Character report-table name, or `NULL` (default) for the first report
  in the file.

- checkpoint:

  Character checkpoint name (default `"Current"`).

## Value

A `data.frame`: the report columns, prefixed with a `SimulationName`
column when the report is simulation-keyed.

## Examples

``` r
if (FALSE) { # apsimR::apsim_available()
# d <- apsim_read(run$db, report = "Report")
}
```
