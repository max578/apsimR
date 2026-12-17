# apsimR

apsimR runs APSIM Next Generation, the agricultural systems simulator,
from R and analyses what it returns. It calibrates parameters against
observations, ranks inputs by global sensitivity analysis, replaces a
slow simulation by a fast emulator, compares simulated with observed
values, and simulates data with a known treatment effect to test methods
of causal inference.

Simulator runs sometimes fail. apsimR leaves failed runs out, warns with
the number and the simulator’s message, lists the settings that failed,
and gives no result when too many are lost. Every result records the
APSIM version that produced it.

## Related packages

- [apsimx](https://CRAN.R-project.org/package=apsimx) inspects, reads,
  edits and runs APSIM Next Generation and APSIM Classic simulation
  files.
- [sensitivity](https://CRAN.R-project.org/package=sensitivity) screens
  factors and runs global sensitivity analysis on the outputs of any
  model. apsimR uses it.
- [BayesianTools](https://CRAN.R-project.org/package=BayesianTools)
  provides MCMC and SMC samplers and diagnostics, with a focus on
  calibrating complex system models.

apsimx is the closest: it gives detailed control over individual APSIM
files. apsimR works one level up: it runs a simulation over many
settings, and covers calibration, sensitivity analysis, emulation and
validation.

## Install

``` r

# install.packages("remotes")
remotes::install_github("max578/apsimR")
```

To run simulations you also need [APSIM Next
Generation](https://www.apsim.info/) (\>= 2024.1) and the .NET 8.0
runtime;
[`apsim_available()`](https://max578.github.io/apsimR/reference/apsim_available.md)
tells you whether apsimR can find them. Without APSIM the package
installs and loads, and functions that need it return an object that
says so.

The functions
[`apsim_server()`](https://max578.github.io/apsimR/reference/apsim_server.md),
[`apsim_run()`](https://max578.github.io/apsimR/reference/apsim_run.md)
and
[`apsim_output()`](https://max578.github.io/apsimR/reference/apsim_output.md)
use the server that comes with APSIM. The server of APSIM 2026.5 cannot
run the usual simulation files. Use
[`apsim_predict()`](https://max578.github.io/apsimR/reference/apsim_predict.md)
and
[`apsim_forward_model()`](https://max578.github.io/apsimR/reference/apsim_forward_model.md),
which do not need it.

## Minimal example

``` r

library(apsimR)

apsim_available()

# Run the wheat example that comes with APSIM, and look at the output.
if (apsim_available()) {
  m <- apsim_predict(apsim_example("Wheat"))
  head(m@outputs)
}
```

See
[`vignette("apsimR")`](https://max578.github.io/apsimR/articles/apsimR.md)
for a tour of the package.

## Contributing

Bug reports and suggestions are welcome as [GitHub
issues](https://github.com/max578/apsimR/issues).

## Citation

``` r

citation("apsimR")
```

## Licence

apsimR is under the MIT licence; see
[LICENSE.md](https://max578.github.io/apsimR/LICENSE.md).

APSIM is not part of apsimR and has its own licence, which you accept
when you download it: the [General Use
Licence](https://github.com/APSIMInitiative/ApsimX/blob/master/LICENSE.md)
of the APSIM Initiative. It is free of charge for what the licence calls
general use, which includes making the data or results publicly
available. Read it before you use APSIM for commercial or confidential
work.
