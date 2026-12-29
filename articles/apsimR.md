# Getting started with apsimR

``` r

library(apsimR)
has_apsim <- apsimR::apsim_available()
```

## Why

You have an APSIM Next Generation file and want to do more with it than
run it once: fit it to your observations, find out which settings
matter, or compare it with what you measured. This vignette shows how to
do that from R, and what apsimR returns on a computer without APSIM.

## What

| To | Use |
|----|----|
| read, change and write a simulation file | [`apsim_sim()`](https://max578.github.io/apsimR/reference/apsim_sim.md), [`apsim_edit()`](https://max578.github.io/apsimR/reference/apsim_edit.md), [`apsim_write()`](https://max578.github.io/apsimR/reference/apsim_write.md) |
| run it | [`apsim_predict()`](https://max578.github.io/apsimR/reference/apsim_predict.md) |
| fit a response curve to its output | [`apsim_estimate()`](https://max578.github.io/apsimR/reference/apsim_estimate.md) |
| find the parameters that match observations | [`apsim_calibrate()`](https://max578.github.io/apsimR/reference/apsim_calibrate.md) |
| see which parameters matter | [`apsim_sensitivity()`](https://max578.github.io/apsimR/reference/apsim_sensitivity.md) |
| replace it by a fast approximation | [`apsim_emulate()`](https://max578.github.io/apsimR/reference/apsim_emulate.md) |
| compare simulated with observed values | [`apsim_validate()`](https://max578.github.io/apsimR/reference/apsim_validate.md) |
| simulate data with a known treatment effect | [`apsim_ground_truth()`](https://max578.github.io/apsimR/reference/apsim_ground_truth.md) |

Calibration, sensitivity analysis, emulation and simulated treatment
data all do the same thing underneath: they run APSIM for many parameter
settings and take a few numbers from each run.
[`apsim_forward_model()`](https://max578.github.io/apsimR/reference/apsim_forward_model.md)
builds that step, and
[`apsim_design()`](https://max578.github.io/apsimR/reference/apsim_design.md)
chooses the settings. You can use both yourself.

Each analysis returns an object that holds the estimates or the
simulated values together with the APSIM version, the seed and the
settings.

## Do

### Is the simulator available, and what happens when it is not?

apsimR installs and loads without APSIM. These two functions tell you
what it found:

``` r

apsim_available()
#> [1] FALSE
apsim_version()
#> [1] NA
```

Without APSIM, a function that needs it returns an `apsim_abstention`,
an object that gives the reason. Here apsimR is pointed at a program
that does not exist, to show what you would see:

``` r

# A minimal simulation file, and a deliberately wrong simulator path.
f <- tempfile(fileext = ".apsimx")
writeLines(paste0('{"$type":"Models.Core.Simulations, Models",',
                  '"Name":"Simulations","Children":[]}'), f)
apsim_configure(models = file.path(tempdir(), "no-such-Models"))

res <- apsim_predict(f)
is_apsim_abstention(res)
#> [1] TRUE
res$reason
#> [1] "runtime_unavailable"

apsim_configure() # revert to auto-discovery
```

### Reading a simulation file

An `.apsimx` file is a tree of model nodes.
[`apsim_sim()`](https://max578.github.io/apsimR/reference/apsim_sim.md)
reads it and
[`apsim_simulations()`](https://max578.github.io/apsimR/reference/apsim_simulations.md)
lists the simulations in it. The wheat example comes with APSIM.

APSIM was not installed where this page was made, so its wheat example
is not shown.

### Prediction

[`apsim_predict()`](https://max578.github.io/apsimR/reference/apsim_predict.md)
runs the file and returns the simulated report in `outputs`. Your file
is not changed: APSIM runs on a copy, which still finds weather files
that yours names by a relative path.

APSIM was not installed where this page was made, so no run is shown.

### Fitting a response curve

[`apsim_estimate()`](https://max578.github.io/apsimR/reference/apsim_estimate.md)
runs a file whose report varies an input, for example the nitrogen rate,
and fits a curve to the output. The default is a curve that levels off,
known in crop nutrition by the name of Mitscherlich:

``` math
y(x) = y_0 + y_{\max}\left(1 - e^{-r x}\right),
```

where $`y_0`$ is the yield without the input, $`y_{\max}`$ the most it
can add, and $`r`$ how soon the response levels off. The fit is by
nonlinear least squares. The example below uses made-up yields, so that
it needs no simulator; it calls the function that
[`apsim_estimate()`](https://max578.github.io/apsimR/reference/apsim_estimate.md)
uses inside.

``` r

set.seed(1)
n_rate <- seq(0, 200, by = 10)
yield <- 1.1 + 4.2 * (1 - exp(-0.018 * n_rate)) +
  stats::rnorm(length(n_rate), 0, 0.1)
est_params <- apsimR:::.apsim_fit_response(n_rate, yield,
                                           response = "mitscherlich")
est_m <- apsim_manifest("parameters", "demo", params = est_params)
```

|  ymax |  rate |    y0 |
|------:|------:|------:|
| 4.259 | 0.018 | 1.072 |

Response curve fitted to the made-up yields. {.table}

### Running many settings

[`apsim_forward_model()`](https://max578.github.io/apsimR/reference/apsim_forward_model.md)
returns a function. Give that function a matrix with one row per
parameter setting, and it runs APSIM once per row and returns one row of
output for each. A run that fails gives a row of `NA`, and the attribute
`"failures"` holds the simulator’s message for each. The call below
would make three runs, so it is shown and not evaluated.

``` r

fm <- apsim_forward_model(
  apsim_example("Wheat"),
  parm_paths = "[Fertilise at sowing].Script.Amount",
  output = "Yield")
fm(matrix(c(0, 100, 200), ncol = 1L)) # three nitrogen rates -> three yields
```

[`apsim_design()`](https://max578.github.io/apsimR/reference/apsim_design.md)
chooses the settings. The default is a Latin hypercube, which spreads
the points evenly over the ranges you give:

``` r

d_design <- apsim_design(
  c("[Sow using a variable rule].Script.Population",
    "[Fertilise at sowing].Script.Amount"),
  lower = c(50, 0), upper = c(200, 200), n = 5L, seed = 1L)
```

| \[Sow using a variable rule\].Script.Population | \[Fertilise at sowing\].Script.Amount |
|---:|---:|
| 176.2 | 167.1 |
| 70.6 | 135.4 |
| 103.1 | 99.9 |
| 131.5 | 39.7 |
| 151.4 | 71.1 |

Five settings of two parameters, chosen by a Latin hypercube. {.table}

The calibration, sensitivity, emulation and treatment examples below
each need between eight and several hundred runs. At several seconds a
run that is too long for this page, so you see the call and not its
result.

### When runs fail

Some settings make APSIM stop, or leave a run without output. apsimR
never fills such a run with a made-up value. It leaves the run out,
warns with the number of failures and the simulator’s message, and lists
the settings that failed. When more than a tenth of the runs fail, it
returns an `apsim_abstention` instead of a result; `max_fail_frac`
changes that share. The ensemble smoother runs each parameter set
several times, so there the share is of parameter sets. (The optimiser
described next is the exception: it treats a failed run as a very poor
fit and goes on.) Look at the settings that failed before you use the
rest. Failures often sit together in one corner of the ranges, and the
result then says nothing about that corner.

### Calibration

[`apsim_calibrate()`](https://max578.github.io/apsimR/reference/apsim_calibrate.md)
finds the parameters whose simulated output comes closest to your
observations, within the ranges you give. There are two ways:

- `backend = "optim"` gives one estimate by least squares. `max_runs`
  limits the number of simulator runs; at the limit the function warns
  and returns the best run so far.
- `backend = "ies"` gives an ensemble of parameter sets that shows how
  uncertain the estimate is. It uses the iterative ensemble smoother of
  the PESTO package and is the default when PESTO is installed (0.13.0
  or later).

Several observations can be fitted together: give a named vector, in any
order, whose names are those of the outputs. The example shows the call.
With a single yield there is nothing to choose between two sets of
parameters that both reach it, so a real calibration needs more
observations than parameters.

``` r

apsim_calibrate(
  apsim_example("Wheat"),
  parm_paths = "[Fertilise at sowing].Script.Amount",
  lower = 0, upper = 250,
  observed = c(Yield = 2200), output = "Yield",
  backend = "ies", n_real = 50L, seed = 1L)
```

### Sensitivity analysis

[`apsim_sensitivity()`](https://max578.github.io/apsimR/reference/apsim_sensitivity.md)
shows which inputs drive an output. Morris screening, the default, ranks
them with few runs: `morris_r` times one more than the number of inputs.
`mu_star` is the size of an input’s effect, and a large `sigma` means
that the effect changes with the other inputs or along the range. The
Sobol method needs `sobol_n` times two more than the number of inputs.
It divides the variance of the output among the inputs: `S` is the share
of an input alone, `T` its share including interactions.

``` r

apsim_sensitivity(
  apsim_example("Wheat"),
  parm_paths = c("[Fertilise at sowing].Script.Amount",
                "[Sow using a variable rule].Script.Population"),
  lower = c(0, 50), upper = c(250, 200),
  output = "Yield", method = "morris", morris_r = 10L, seed = 1L)
```

### Emulation

One APSIM run takes seconds, and some analyses need thousands.
[`apsim_emulate()`](https://max578.github.io/apsimR/reference/apsim_emulate.md)
runs APSIM at the points of a design, fits a Gaussian process to the
results, and then predicts other settings at once, with a standard
deviation. It also reports how well each point is predicted from the
others. The default is an exact Gaussian process with the kernel

``` math
k(x, x') = \sigma_f^2 \exp\!\left(-\tfrac{1}{2}\sum_{j=1}^{p}
  \frac{(x_j - x_j')^2}{\ell_j^2}\right) + \sigma_n^2 \,\mathbb{1}[x = x'],
```

where each input has its own length-scale $`\ell_j`$. The length-scales,
the signal variance $`\sigma_f^2`$ and the noise variance $`\sigma_n^2`$
are estimated by maximum marginal likelihood (Rasmussen and Williams,
2006). The example fits a known function of one input, so that it needs
no simulator; it uses the functions that
[`apsim_emulate()`](https://max578.github.io/apsimR/reference/apsim_emulate.md)
calls inside.

``` r

set.seed(1)
truth <- function(x) sin(x) + 0.1 * x
xtr <- matrix(seq(0, 10, length.out = 12), ncol = 1L)
ytr <- truth(xtr[, 1L])

# Leave one out: refit on the other 11 points and predict the one left out.
loo <- t(vapply(seq_len(nrow(xtr)), function(i) {
  gp <- apsimR:::.apsim_gp_train(xtr[-i, , drop = FALSE], ytr[-i])
  pr <- apsimR:::.apsim_gp_predict(gp, xtr[i, , drop = FALSE])
  c(mean = pr$mean, sd = pr$sd)
}, numeric(2)))
loo_rmse <- sqrt(mean((ytr - loo[, "mean"])^2))
lo <- loo[, "mean"] - 1.96 * loo[, "sd"]
hi <- loo[, "mean"] + 1.96 * loo[, "sd"]
covered <- ytr >= lo & ytr <= hi
```

``` r

loo_df <- data.frame(
  x = xtr[, 1L], y_true = ytr, y_mean = loo[, "mean"], lo = lo, hi = hi,
  covered = ifelse(covered, "within 95% interval", "outside 95% interval"))
ggplot2::ggplot(loo_df, ggplot2::aes(x = x)) +
  ggplot2::geom_ribbon(ggplot2::aes(ymin = lo, ymax = hi),
                       fill = "grey80", alpha = 0.5) +
  ggplot2::geom_line(ggplot2::aes(y = y_mean), colour = "#0072B2") +
  ggplot2::geom_point(ggplot2::aes(y = y_true, colour = covered), size = 2.6) +
  ggplot2::scale_colour_manual(
    name = NULL,
    values = c("within 95% interval" = "#009E73",
              "outside 95% interval" = "#D55E00")) +
  ggplot2::labs(
    x = "x (arbitrary input units)", y = "y (arbitrary output units)",
    title = "Leave-one-out predictions from the exact GP",
    subtitle = sprintf("RMSE = %.3f | 95%% coverage = %d / %d points",
                       loo_rmse, sum(covered), length(covered))) +
  ggplot2::theme_minimal()
```

![Twelve points of a known function (dots), each predicted from the
other eleven by the emulator (line, with its 95% interval shaded).
Colour shows whether a point lies inside its
interval.](apsimR_files/figure-html/fig-loo-1.png)

Twelve points of a known function (dots), each predicted from the other
eleven by the emulator (line, with its 95% interval shaded). Colour
shows whether a point lies inside its interval.

Twelve points are too few to judge the intervals. In your own work, read
`coverage95`, the share of left-out points inside their 95% interval. It
can be well below 95%.

With the simulator, the same takes one call. This one would run APSIM
thirty times:

``` r

em <- apsim_emulate(
  apsim_example("Wheat"),
  parm_paths = "[Fertilise at sowing].Script.Amount",
  lower = 0, upper = 250, output = "Yield", n = 30L, seed = 1L)
em                                       # prints the LOO diagnostics
predict(em, matrix(c(75, 175), ncol = 1L))
```

### Validation

[`apsim_validate()`](https://max578.github.io/apsimR/reference/apsim_validate.md)
compares simulated with observed values. It reports the size of the
error (RMSE, MAE), its direction (mean error, percent bias) and the
skill compared with the observed mean (Nash-Sutcliffe efficiency,
Willmott’s index of agreement, RSR), and gives a grade. Simulated values
can be the result of
[`apsim_predict()`](https://max578.github.io/apsimR/reference/apsim_predict.md),
a data frame or a vector; `by` matches the rows of two tables, for
example by date.

``` r

observed <- c(2.1, 3.4, 4.0, 5.2, 6.1)
simulated <- c(2.0, 3.6, 3.8, 5.1, 5.9)
v <- apsim_validate(simulated, observed)
```

|   n |    me |  mae |  rmse |   nse |   r2 |     d |   rsr |  pbias |
|----:|------:|-----:|------:|------:|-----:|------:|------:|-------:|
|   5 | -0.08 | 0.16 | 0.167 | 0.986 | 0.99 | 0.996 | 0.107 | -1.923 |

Comparison of five simulated with five observed values (grade: very
good). {.table}

An observed-versus-predicted plot is available through
[`apsim_validation_plot()`](https://max578.github.io/apsimR/reference/apsim_validation_plot.md)
when `ggplot2` is installed:

``` r

apsim_validation_plot(v)
```

![Simulated against observed values for the five made-up pairs, with the
1:1 line of perfect
agreement.](apsimR_files/figure-html/validate-plot-1.png)

Simulated against observed values for the five made-up pairs, with the
1:1 line of perfect agreement.

### Data with a known treatment effect

In an experiment each plot is either treated or not, so the true effect
on that plot is never seen. A simulator can run the same plot both ways.
[`apsim_ground_truth()`](https://max578.github.io/apsimR/reference/apsim_ground_truth.md)
does this for a set of units that differ, for example in sowing density.
It then lets chance, or one of the differences between the units, decide
who is treated, and returns the data a researcher would have seen
together with the true effect. Use it to test a method of causal
inference. In the data, `W` is 1 for a treated unit and 0 otherwise, and
`Y` is the outcome. Each unit needs two runs, so this example has only
four units:

``` r

units <- data.frame(
  `[Sow using a variable rule].Script.Population` = c(80, 120, 160, 200),
  check.names = FALSE)
gt <- apsim_ground_truth(
  apsim_example("Wheat"),
  treatment = "[Fertilise at sowing].Script.Amount",
  control = 0, treated = 150, units = units, output = "Yield",
  assignment = "confounded",
  confounder = "[Sow using a variable rule].Script.Population", seed = 1L)

gt                   # prints the true ATE and the (biased) naive difference
head(gt@observed)    # covariates, W and Y: what a researcher would have
gt@truth$ate         # the true average effect
```

When a difference between units also decides who is treated, the plain
difference in means is biased. A method that takes the covariates into
account should come closer to `gt@truth$ate`. To see that, use many
units: four show the call and test nothing.

### Passing results on

apsimR is one of a set of R packages, the Crop Analytics Orchestra, that
read each other’s results in one format.
[`as_orchestra_manifest()`](https://max578.github.io/apsimR/reference/as_orchestra_manifest.md)
converts any apsimR result to it.
[`verify_manifest()`](https://max578.github.io/apsimR/reference/verify_manifest.md)
checks that the contents have not been changed since.

``` r

om <- as_orchestra_manifest(v)
om
#> <orchestra_manifest>
#>   schema:   2.0.0-draft
#>   emitter:  apsimR 0.3.2.9000
#>   target:   predictions
#>   method:   apsim:validate
#>   run_id:   apsimR-8124ba10b764
#>   verdict:  very good
#>   outputs:  5 rows x 2 cols
#>   hash:     sha256:8124ba10b76475f322f9bffeadb3776a15ca0c35f2c2a9db2591a98a3572e63f
verify_manifest(om)$ok
#> [1] TRUE
```

[`as_pesto_manifest()`](https://max578.github.io/apsimR/reference/as_pesto_manifest.md)
converts the result of
[`apsim_calibrate()`](https://max578.github.io/apsimR/reference/apsim_calibrate.md)
with `backend = "ies"` for use with PESTO’s own functions.

## Read

- The response curve fitted to made-up yields has `ymax` 4.26, `rate`
  0.0182 and `y0` 1.07. The yields were made with 4.2, 0.018 and 1.1.
- Left out in turn, the twelve points of the emulator example are
  predicted with an error (RMSE) of 0.007, and 12 of 12 lie inside their
  95% interval.
- The five simulated values of the validation example are graded very
  good: Nash-Sutcliffe efficiency 0.99, RMSE 0.167, percent bias -1.9.
  In the figure the points lie close to the 1:1 line, on both sides of
  it.

## Limits

- The calibration, sensitivity, emulation and treatment-effect examples
  show the call and not its result, because of the time they take.
- The grade of
  [`apsim_validate()`](https://max578.github.io/apsimR/reference/apsim_validate.md)
  uses the limits of Moriasi et al. (2007), which were set for monthly
  streamflow and not for crop yield. It rests on the Nash-Sutcliffe
  efficiency alone; read `rsr` and `pbias` with it.
- The server of APSIM 2026.5 cannot run the usual simulation files, so
  [`apsim_server()`](https://max578.github.io/apsimR/reference/apsim_server.md)
  and
  [`apsim_run()`](https://max578.github.io/apsimR/reference/apsim_run.md)
  are of no use with that version. The other functions do not need it.

## What to read next

- The help page of each function has an example that runs when APSIM is
  installed.
- *Getting Started with PESTO* explains the ensemble smoother behind
  `apsim_calibrate(backend = "ies")`.
- *Getting started with decideR* takes a result in the common format to
  a decision.

## References

Moriasi, D. N., Arnold, J. G., Van Liew, M. W., Bingner, R. L., Harmel,
R. D., & Veith, T. L. (2007). Model evaluation guidelines for systematic
quantification of accuracy in watershed simulations. *Transactions of
the ASABE*, 50(3), 885-900. <https://doi.org/10.13031/2013.23153>

Rasmussen, C. E., & Williams, C. K. I. (2006). *Gaussian processes for
machine learning*. MIT Press.
<https://doi.org/10.7551/mitpress/3206.001.0001>

## Reproduce

All random examples use seed 1.

``` r

apsim_version()
#> [1] NA
sessionInfo()
#> R version 4.6.2 (2026-10-29)
#> Platform: x86_64-pc-linux-gnu
#> Running under: Ubuntu 26.04.1 LTS
#> 
#> Matrix products: default
#> BLAS:   /usr/lib/x86_64-linux-gnu/openblas-pthread/libblas.so.3 
#> LAPACK: /usr/lib/x86_64-linux-gnu/openblas-pthread/libopenblasp-r0.3.32.so;  LAPACK version 3.12.0
#> 
#> locale:
#>  [1] LC_CTYPE=C.UTF-8       LC_NUMERIC=C           LC_TIME=C.UTF-8       
#>  [4] LC_COLLATE=C.UTF-8     LC_MONETARY=C.UTF-8    LC_MESSAGES=C.UTF-8   
#>  [7] LC_PAPER=C.UTF-8       LC_NAME=C              LC_ADDRESS=C          
#> [10] LC_TELEPHONE=C         LC_MEASUREMENT=C.UTF-8 LC_IDENTIFICATION=C   
#> 
#> time zone: UTC
#> tzcode source: system (glibc)
#> 
#> attached base packages:
#> [1] stats     graphics  grDevices utils     datasets  methods   base     
#> 
#> other attached packages:
#> [1] apsimR_0.3.2.9000
#> 
#> loaded via a namespace (and not attached):
#>  [1] gtable_0.3.6       jsonlite_2.1.0     dplyr_1.2.1        compiler_4.6.2    
#>  [5] tidyselect_1.2.1   Rcpp_1.1.2         jquerylib_0.1.4    systemfonts_1.3.6 
#>  [9] scales_1.4.0       textshaping_1.1.0  yaml_2.3.12        fastmap_1.2.0     
#> [13] ggplot2_4.0.5      R6_2.6.1           labeling_0.4.3     generics_0.1.4    
#> [17] knitr_1.53         tibble_3.3.1       desc_1.4.3         bslib_0.12.0      
#> [21] pillar_1.11.1      RColorBrewer_1.1-3 rlang_1.3.0        cachem_1.1.0      
#> [25] xfun_0.64          fs_2.1.0           sass_0.5.0         S7_1.0.1          
#> [29] otel_0.3.0         cli_3.6.6          pkgdown_2.2.1      withr_3.0.3       
#> [33] magrittr_2.0.5     digest_0.6.39      grid_4.6.2         lifecycle_1.0.5   
#> [37] vctrs_0.7.4        evaluate_1.0.5     glue_1.8.1         farver_2.1.2      
#> [41] ragg_1.6.0         lhs_1.3.0          rmarkdown_2.33     tools_4.6.2       
#> [45] pkgconfig_2.0.3    htmltools_0.5.9
```
