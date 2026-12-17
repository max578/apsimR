# apsimR: Run 'APSIM' Next Generation and Analyse Its Output

Runs the agricultural systems simulator 'APSIM' Next Generation from R
and analyses its output. Reads, edits and runs simulation files;
calibrates parameters against observations with a bounded optimiser or,
through 'PESTO', an iterative ensemble smoother; ranks inputs by global
sensitivity analysis (Morris and Sobol); fits a Gaussian-process
emulator with leave-one-out checks; compares simulated with observed
values; and simulates data in which the true effect of a treatment is
known, to test methods of causal inference. Every result records the
version of 'APSIM' that produced it and a hash of its contents. 'APSIM'
is installed separately, under its own licence. Without it the package
still installs and loads, and the functions that need it say so instead
of failing.

## See also

Useful links:

- <https://github.com/max578/apsimR>

- <https://max578.github.io/apsimR/>

- Report bugs at <https://github.com/max578/apsimR/issues>

## Author

**Maintainer**: Max Moldovan <max.moldovan@adelaide.edu.au>
([ORCID](https://orcid.org/0000-0001-9680-8474)) \[copyright holder\]

Authors:

- Max Moldovan <max.moldovan@adelaide.edu.au>
  ([ORCID](https://orcid.org/0000-0001-9680-8474)) \[copyright holder\]
