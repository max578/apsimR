# Changelog

## apsimR (development version)

- apsimR needs PESTO 0.13.0 or later for
  `apsim_calibrate(backend = "ies")`, `apsim_emulate(backend = "pesto")`
  and
  [`as_pesto_manifest()`](https://max578.github.io/apsimR/reference/as_pesto_manifest.md).
  Earlier versions could give a wrong posterior without a warning. With
  one of them installed these functions now return an `apsim_abstention`
  that names both versions; the default backend of
  [`apsim_calibrate()`](https://max578.github.io/apsimR/reference/apsim_calibrate.md)
  does too, and does not change to `optim`.
- Values are paired by name, and a name that matches nothing is an
  error. Results of these calls could be wrong before without a message:
  - [`predict()`](https://rdrr.io/r/stats/predict.html) on an emulator
    and the function that
    [`apsim_forward_model()`](https://max578.github.io/apsimR/reference/apsim_forward_model.md)
    returns now use the column names of their input. They used the order
    of the columns. The names `par1`, `par2`, … that PESTO gives to an
    ensemble without names still go by position.
  - [`apsim_validate()`](https://max578.github.io/apsimR/reference/apsim_validate.md)
    uses `by` when `predicted` is the result of
    [`apsim_predict()`](https://max578.github.io/apsimR/reference/apsim_predict.md).
    It paired the rows by position.
  - [`apsim_calibrate()`](https://max578.github.io/apsimR/reference/apsim_calibrate.md)
    stops when a name in `observed` is not an output. With
    `backend = "ies"` and PESTO before 0.12.1, observations given in
    another order than the outputs were compared with the wrong output.
  - [`apsim_calibrate()`](https://max578.github.io/apsimR/reference/apsim_calibrate.md)
    uses the names of `weights`, `obs_sd`, `lower` and `upper`, and
    keeps each weight with its observation when another observation is
    missing.
  - [`apsim_ground_truth()`](https://max578.github.io/apsimR/reference/apsim_ground_truth.md)
    takes one value for `control` and one for `treated`. Several values
    were spread over the units and the effects mixed up. `prob` must be
    one number between 0 and 1.
  - `target` must be one of the outputs. The Morris method took the
    first of several names.
  - Runs whose `output` function returns its values in another order are
    put in order. A run that returns other names counts as failed.
- `lower`, `upper`, `weights` and `obs_sd` must have one value or one
  for each parameter or observation. Longer vectors were cut and shorter
  ones repeated.
- [`apsim_calibrate()`](https://max578.github.io/apsimR/reference/apsim_calibrate.md)
  is stricter. `weights` must not be negative, and is an error with
  `backend = "ies"`, which ignored it. An observed value of 0 needs
  `obs_sd`: its default was so small that this one observation decided
  the fit. Infinite observations are an error.
- `apsim_calibrate(backend = "ies")` returns parameter sets inside
  `lower` and `upper`, and warns when more than half of them had to be
  moved back to a bound.
- `apsim_validate(by = )` works when the value columns have different
  names. It stops when an observation matches several simulated rows,
  and warns about observations without a match. Pairs with a missing
  value give a warning, infinite values an error.
- A column name as `output` does not work for a report of several
  simulations: each run fails with a message that says so. It gave the
  last row, which belongs to one of them. Give a function, or your own
  `reduce` in
  [`apsim_forward_model()`](https://max578.github.io/apsimR/reference/apsim_forward_model.md).
- Numbers stored as a factor are read by their labels. Their internal
  codes were used.
- `apsim_emulate(backend = "pesto")` works; it always stopped with “Not
  a matrix”.
- [`apsim_run()`](https://max578.github.io/apsimR/reference/apsim_run.md)
  stops when `changes` has no names. It ignored them.
- Settings in a table that also holds text keep all digits of their
  numbers.
- [`apsim_estimate()`](https://max578.github.io/apsimR/reference/apsim_estimate.md)
  fits the Mitscherlich curve whatever the unit of `x`. It says when `x`
  has too few distinct values, and warns about rows with missing values.
- The Sobol method of
  [`apsim_sensitivity()`](https://max578.github.io/apsimR/reference/apsim_sensitivity.md)
  returns `NA` with a warning when the output is the same in every run.
  It stopped with an unclear error.
- `apsim_calibrate(backend = "ies")` no longer inflates the ensemble by
  default (`inflation = 0`, was `0.8`). The old default made the
  posterior several times too wide. Rerun earlier `ies` calibrations.
- `apsim_calibrate(backend = "ies")` works with PESTO 0.13.0, whose
  result leaves out the parameter sets that failed. `max_fail_frac` is
  now the share of parameter sets that failed, not of runs, and
  `metadata$failed` holds their settings.
- [`apsim_sensitivity()`](https://max578.github.io/apsimR/reference/apsim_sensitivity.md)
  no longer replaces the output of a failed run by the average of the
  others. It leaves out the trajectory or base row that the run belongs
  to.
  [`apsim_sensitivity()`](https://max578.github.io/apsimR/reference/apsim_sensitivity.md),
  [`apsim_emulate()`](https://max578.github.io/apsimR/reference/apsim_emulate.md),
  [`apsim_ground_truth()`](https://max578.github.io/apsimR/reference/apsim_ground_truth.md)
  and
  [`apsim_calibrate()`](https://max578.github.io/apsimR/reference/apsim_calibrate.md)
  now warn with the number of failed runs and the simulator’s message.
  They return an `apsim_abstention` when more than `max_fail_frac` (new
  argument, default 0.1) of the runs fail, except the `optim` backend,
  which treats a failed run as a poor fit. The `ies` backend returns
  only the parameter sets that ran. The settings that failed are in
  `metadata$failed` of a sensitivity analysis and in the `failed`
  property of an emulator or a simulated treatment study.
- [`apsim_sensitivity()`](https://max578.github.io/apsimR/reference/apsim_sensitivity.md)
  returns one row for one parameter; it returned one row per trajectory.
  The Sobol method says that it needs two parameters or more.
- `apsim_calibrate(backend = "optim")` uses gradient steps of 1% and
  then 0.1% of each parameter’s range; with the smaller steps before it
  could run on for hours. It runs no setting twice and returns the best
  run. `max_runs` (new argument, default 200) limits the number of runs.
  A failed run no longer ends the calibration.
- Weather and other files that a simulation file names by a relative
  path are found in every run and after
  [`apsim_edit()`](https://max578.github.io/apsimR/reference/apsim_edit.md).
- When a run fails, the result gives the simulator’s message and not the
  end of its stack trace.
  [`apsim_forward_model()`](https://max578.github.io/apsimR/reference/apsim_forward_model.md)
  returns the messages of failed rows in the attribute `"failures"`.
- [`apsim_run()`](https://max578.github.io/apsimR/reference/apsim_run.md)
  says when the server of APSIM 2026.5 cannot run a file, and what to
  use instead.
- The README says under which licence APSIM itself comes.
- Attaching the package prints a message: this is a development release,
  all exports are experimental, and it is not on CRAN.
- [`apsim_forward_model()`](https://max578.github.io/apsimR/reference/apsim_forward_model.md)
  gains `cores`: with `cores > 1` the realisations run in parallel, one
  forked R process and one `Models` process per run, in row order
  (serial on Windows).
- [`apsim_run()`](https://max578.github.io/apsimR/reference/apsim_run.md)
  and
  [`apsim_output()`](https://max578.github.io/apsimR/reference/apsim_output.md)
  say that the connection closed when the server has stopped; the
  message could be “ignoring SIGPIPE signal”.
- The package has a logo.
- README carries status badges and lists related packages.
- CI runs lintr (report-only) and test coverage.
- `LICENSE.md` is the plain MIT licence. It still contained the GPL note
  that 0.3.1 had withdrawn.

## apsimR 0.3.2

- Documentation names kernR’s mechanism-consistency test directly.

## apsimR 0.3.1

- Dropped `apsimx` from Suggests. No apsimR function, test or vignette
  uses it; apsimR runs APSIM through the `Models` command line.
- Removed the licence note that the package becomes a GPL combined work
  when installed with `apsimx` or `PESTO`: `apsimx` is no longer
  suggested and PESTO is MIT-licensed since 0.11.0.

## apsimR 0.3.0

- The package vignette was brought to the orchestra’s vignette quality
  bar: a fixed Why/What/Do/Read/Limits/What-to-read-next/Reproduce
  shape, a colourblind-safe `ggplot2` leave-one-out figure alongside the
  existing observed-versus-predicted plot,
  [`knitr::kable()`](https://rdrr.io/pkg/knitr/man/kable.html) tables
  for every fitted or designed table, every printed number interpreted
  inline in prose, and guarded, one-sentence-explained skips for every
  simulator-dependent section on a build without APSIM installed.

- apsimR now emits the orchestra’s general result contract natively:
  [`as_orchestra_manifest()`](https://max578.github.io/apsimR/reference/as_orchestra_manifest.md)
  lifts any `apsim_manifest` into an `orchestra_manifest` at schema
  `2.0.0-draft`, with
  [`verify_manifest()`](https://max578.github.io/apsimR/reference/verify_manifest.md)
  for payload integrity and
  [`manifest_summary()`](https://max578.github.io/apsimR/reference/manifest_summary.md)
  for a typed verdict. The class carries the federation’s bare class
  identity and the reference integrity-hash recipe, so a consumer
  (decideR, conductoR, optimix) reads an apsimR result with no special
  casing; a sensitivity table maps onto the contract’s `parameters`
  target and an emulator or validation onto `predictions`, with the
  original apsimR target preserved in `metadata$apsim_target` and a
  validation verdict lifted into the typed `summary`.

- [`as_pesto_manifest()`](https://max578.github.io/apsimR/reference/as_pesto_manifest.md)
  now produces a `pesto_ensemble_manifest` that PESTO itself verifies.
  The bridge previously abstained on every payload apsimR emits: it
  passed apsimR’s method vocabulary and apsimR’s own payload hash
  straight into PESTO’s ensemble contract, which accepts neither. It now
  translates the method onto PESTO’s enum, assembles the row-aligned
  parameter and simulated-observation ensemble the contract requires,
  and re-hashes with PESTO’s own payload recipe. Results that are not
  ensemble inversions – a prediction, a screening table, an emulator, a
  validation – now abstain with a reason that names the requirement and
  points at
  [`as_orchestra_manifest()`](https://max578.github.io/apsimR/reference/as_orchestra_manifest.md),
  instead of returning an opaque validator error.

- `apsim_calibrate(backend = "ies")` keeps the simulated-observation
  ensemble and the assimilation context (observation targets and
  weights) in the result’s metadata instead of summarising them away;
  both backends now record the assimilation context under the same
  names.

- The
  [`as_pesto_manifest()`](https://max578.github.io/apsimR/reference/as_pesto_manifest.md)
  test suite gained a positive path. The only bridge test skipped
  whenever `PESTO` was installed, so the success path had no coverage at
  all; the new tests run with `PESTO` present and assert against PESTO’s
  own validator and hash verifier, and the contract tests assert against
  an independently authored sibling implementation of the same contract.

- Added a GitHub Actions R-CMD-check workflow. Tests that need the APSIM
  simulator or the optional `optimix` package skip on the runner.

- Added a `README.md` with a purpose statement, install instructions and
  a minimal runnable example.

- Documented
  [`apsim_fact_status()`](https://max578.github.io/apsimR/reference/apsim_fact_status.md)’s
  previously-undocumented `@examples`.

- Vignette: the emulation section now exercises the real exact-GP
  training and prediction pair on a genuine leave-one-out pass, with a
  plotted diagnostic, instead of demonstrating
  [`stats::smooth.spline`](https://rdrr.io/r/stats/smooth.spline.html)
  under a Gaussian-process label; the estimation section calls the same
  internal fitter
  [`apsim_estimate()`](https://max578.github.io/apsimR/reference/apsim_estimate.md)
  uses instead of a hand-rolled
  [`nls()`](https://rdrr.io/r/stats/nls.html) call; both sections now
  state the governing equation (the Mitscherlich dose-response, the ARD
  squared-exponential kernel) rather than leaving the mathematics
  implicit in R code; the validation section now renders the
  observed-versus-predicted plot instead of only describing it; and
  `mu.star` is corrected to the emitted `mu_star`.

- [`apsim_validate()`](https://max578.github.io/apsimR/reference/apsim_validate.md)’s
  documentation now states the Moriasi et al. (2007) performance bands
  were derived for watershed/streamflow simulation and directs readers
  to the joint NSE/RSR/PBIAS reading the source recommends rather than
  grading on NSE alone. The citation now carries its DOI.

- Corrected
  [`apsim_sensitivity()`](https://max578.github.io/apsimR/reference/apsim_sensitivity.md)’s
  documentation to name the emitted column `mu_star`, not `mu.star`.

- [`apsim_external_facts()`](https://max578.github.io/apsimR/reference/apsim_external_facts.md)
  marks an unchecked fact `"ungrounded"` in the `grounding` column
  instead of `"[unverified]"`;
  [`apsim_fact_status()`](https://max578.github.io/apsimR/reference/apsim_fact_status.md)
  counts both values.

### Exact Gaussian-process emulator

The `"exact"` emulator backend is now a genuine exact Gaussian process.
It previously fixed a single isotropic length-scale by the
median-distance heuristic with unit signal variance and never fitted its
hyperparameters – exact-inference, but never *fitted*, so on an
anisotropic target it neither interpolated the design nor competed with
a reference exact GP (an independent benchmark on the Branin function
found it ~334x less accurate out-of-sample and not interpolating). The
`"exact"` label is now true to its name.

### Behaviour change

- `apsim_emulate(backend = "exact")` (and the internal
  `.apsim_gp_train()`) now fit per-dimension **ARD length-scales**, the
  **signal variance** and the **noise variance** by maximising the exact
  log marginal likelihood (the median heuristic only seeds the
  optimiser, with restarts against a local optimum). Predictions from
  the default backend therefore change – and improve: on the Branin
  benchmark the surrogate’s held-out RMSE now matches a
  marginal-likelihood-fitted `DiceKriging` exact GP (ratio ~0.85x,
  i.e. on par) and it interpolates the training design to ~1e-3 of the
  output range. The public API is unchanged.

### Bug fixes

- The squared-exponential predictive variance now uses the fitted signal
  variance (it was implicitly fixed at one in standardised space), so
  the reported uncertainty scales correctly with the data.

## apsimR 0.2.0

A stabilisation pass on the 0.1.0 core: the simulator-backed edit
round-trip is fixed, the reference documentation is organised for a
published site, and the expensive live oracles are run end-to-end
against the installed APSIM.

### Bug fixes

- [`apsim_edit()`](https://max578.github.io/apsimR/reference/apsim_edit.md)
  now completes the edit round-trip on a real install instead of
  abstaining. APSIM 2026.5’s `--apply` `SaveCommand` resolves an
  *absolute* save target through the process temporary path
  (`Path.GetTempPath()`); under a sandboxed R session that path is the
  per-process confined temporary root, which R cannot write to, so the
  save failed with an `UnauthorizedAccessException` (the identical
  command from a bare shell succeeds – the failure is specific to the R
  process’s temporary-directory confinement, not a config-format
  change). The edit is now run with a *relative* save filename resolved
  against a writable scratch directory, then moved to the requested
  `path`; the source file is still never touched. Grounded against APSIM
  Next Generation 2026.5.8046.0. The live edit test asserts success (no
  tolerated abstention) and that the working directory is restored.

### Documentation

- Adds a `pkgdown` configuration (`_pkgdown.yml`, Bootstrap 5) with the
  reference index grouped by verb family – simulation files,
  run/predict, calibrate/ estimate, sensitivity/emulate, validate,
  causal ground truth (OSSE), the contract manifest, runtime/abstention,
  and external-fact grounding.
  [`pkgdown::check_pkgdown()`](https://pkgdown.r-lib.org/reference/check_pkgdown.html)
  reports no problems and
  [`pkgdown::build_site()`](https://pkgdown.r-lib.org/reference/build_site.html)
  runs clean.

### Verification

- The expensive live oracles (forward-model evaluation, Morris
  sensitivity, Gaussian-process emulation with leave-one-out
  diagnostics, the OSSE ground-truth dataset, and the
  yield-versus-nitrogen monotonicity sign check) were run end-to-end
  against the installed APSIM Next Generation 2026.5.8046.0 via
  `APSIMR_LIVE_TESTS=true` and pass. These tests remain skip-gated so
  the suite stays green without the simulator present.

## apsimR 0.1.0

First formal release. `apsimR` enrols APSIM Next Generation into the
orchestra as a typed, contract-emitting analysis member: every entry
point returns a versioned, provenance-complete `apsim_manifest`
compatible with the `PESTO` ensemble-manifest contract, and abstains
with a typed reason when the simulator or its runtime is absent. The
release consolidates the Phase-1 through Phase-4 walking skeleton, the
inference verbs, the OSSE causal test-bench, and the Independent-Oracle
grounding of the APSIM facts the package asserts.

### New features

- **Independent Oracle Principle (Phase-1 grounding).**
  [`apsim_external_facts()`](https://max578.github.io/apsimR/reference/apsim_external_facts.md)
  /
  [`apsim_fact_status()`](https://max578.github.io/apsimR/reference/apsim_fact_status.md):
  a registry of the class-8 APSIM facts apsimR asserts (DataStore SQLite
  schema, the `"Current"` checkpoint, report columns, manager node
  paths) with the oracle that grounds each. The DataStore schema and
  report columns are grounded by a **replayed real run**
  (`test-datastore-grounding.R`) that asserts the *fact* by name, not
  just non-emptiness – closing the “skip != pass” hole, and grounding
  the schema against a live run rather than the shipped empty `Wheat.db`
  stub. The audit’s inference that `Wheat.AboveGround.Wt` is absent from
  the stock report was corrected by the live oracle: the report emits
  both `Yield` and `Wheat.AboveGround.Wt`. Adds a yield-vs-nitrogen
  monotonicity sign check (opt-in via `APSIMR_LIVE_TESTS`).

- Validation and causal ground truth (Phase 4).
  [`apsim_validate()`](https://max578.github.io/apsimR/reference/apsim_validate.md)
  scores simulated output against observations with the standard
  goodness-of-fit metrics (RMSE, MAE, mean error, Nash-Sutcliffe
  efficiency, Willmott’s d, RSR, percent bias) and a typed verdict
  against the Moriasi et al. (2007) performance bands; it accepts an
  [`apsim_predict()`](https://max578.github.io/apsimR/reference/apsim_predict.md)
  manifest, data frames joined on a key, or vectors, and emits a
  `"validation"` manifest.
  [`apsim_validation_plot()`](https://max578.github.io/apsimR/reference/apsim_validation_plot.md)
  draws observed-versus-predicted when `ggplot2` is present.
  [`apsim_ground_truth()`](https://max578.github.io/apsimR/reference/apsim_ground_truth.md)
  turns the simulator into a known-causal-structure data factory: it
  runs each unit under control and treatment so both potential outcomes
  are known, assigns treatment at random or with covariate confounding,
  and returns an observing-system simulation experiment (OSSE) – the
  observed `(covariates, W, Y)` a causal method consumes, plus the
  recorded individual and average treatment effects it is graded
  against.

- Inference verbs (Phase 3), all over one shared forward model.
  [`apsim_calibrate()`](https://max578.github.io/apsimR/reference/apsim_calibrate.md)
  solves the inverse problem – a bounded
  [`stats::optim`](https://rdrr.io/r/stats/optim.html) point estimate by
  default, or a posterior parameter ensemble through `PESTO`’s iterative
  ensemble smoother (with RTPS inflation) when that package is present;
  several targets calibrate jointly.
  [`apsim_sensitivity()`](https://max578.github.io/apsimR/reference/apsim_sensitivity.md)
  runs global sensitivity analysis – Morris elementary-effect screening
  and Sobol-Jansen variance decomposition (the `sensitivity` package).
  [`apsim_emulate()`](https://max578.github.io/apsimR/reference/apsim_emulate.md)
  fits a Gaussian-process surrogate of an expensive output, returned
  with mandatory leave-one-out diagnostics (RMSE, R^2, 95% coverage) and
  a [`predict()`](https://rdrr.io/r/stats/predict.html) method; the
  default exact-GP backend needs no extra package, and `PESTO`’s GP /
  random-feature surrogates compose when present.

- [`apsim_forward_model()`](https://max578.github.io/apsimR/reference/apsim_forward_model.md)
  exposes the shared core: a closure mapping an `nreal x npar` parameter
  matrix to an `nreal x nobs` observation matrix (the `PESTO`
  forward-model contract), one APSIM `--apply` edit-and-run invocation
  per realisation, failed runs recorded as `NA` rows.
  [`apsim_design()`](https://max578.github.io/apsimR/reference/apsim_design.md)
  builds the parameter points a sweep evaluates (Latin hypercube, grid
  or random).

- The `apsim_manifest` contract enum gains `"sensitivity"` and
  `"emulator"` inferential targets alongside `"predictions"` and
  `"parameters"`.

- First walking skeleton (Phase 1).
  [`apsim_predict()`](https://max578.github.io/apsimR/reference/apsim_predict.md)
  runs APSIM Next Generation over a simulation file and returns the
  simulated reports as a contract-emitting ensemble object;
  [`apsim_estimate()`](https://max578.github.io/apsimR/reference/apsim_estimate.md)
  runs the simulator across an input grid and fits a mechanism (a
  saturating dose-response by default), returning the fitted parameters.
  Both emit an `apsim_manifest` compatible with the `PESTO`
  ensemble-manifest contract via
  [`as_pesto_manifest()`](https://max578.github.io/apsimR/reference/as_pesto_manifest.md).

- Execution layer.
  [`apsim_available()`](https://max578.github.io/apsimR/reference/apsim_available.md),
  [`apsim_version()`](https://max578.github.io/apsimR/reference/apsim_version.md)
  and
  [`apsim_configure()`](https://max578.github.io/apsimR/reference/apsim_configure.md)
  discover and pin the installed `Models` executable and its .NET
  runtime; the command-line factorial path runs a simulation file once
  and reads its outputs from the SQLite DataStore via
  [`apsim_read()`](https://max578.github.io/apsimR/reference/apsim_read.md).
  Entry points that need the simulator return a typed `apsim_abstention`
  when it is absent, so the package is standalone-functional.

- [`apsim_sim()`](https://max578.github.io/apsimR/reference/apsim_sim.md)
  reads an `.apsimx` (JSON) file into a typed, round-trippable object;
  [`apsim_write()`](https://max578.github.io/apsimR/reference/apsim_write.md)
  writes it back;
  [`apsim_edit()`](https://max578.github.io/apsimR/reference/apsim_edit.md)
  applies `[Node].Property = value` edits through APSIM’s own `--apply`
  config mechanism.

- Experimental server client (Phase 2).
  [`apsim_server()`](https://max578.github.io/apsimR/reference/apsim_server.md)
  starts APSIM’s persistent `apsim-server` and speaks its native socket
  protocol from R;
  [`apsim_run()`](https://max578.github.io/apsimR/reference/apsim_run.md)
  (optionally with parameter overrides) and
  [`apsim_output()`](https://max578.github.io/apsimR/reference/apsim_output.md)
  re-run a file held in memory without re-paying the per-run load. This
  is the throughput path for adaptive inner loops. It is marked
  experimental: APSIM’s bundled V1 server has known issues on current
  builds (it can fail to run stock files, and its re-runs degrade), so
  [`apsim_run()`](https://max578.github.io/apsimR/reference/apsim_run.md)
  /
  [`apsim_output()`](https://max578.github.io/apsimR/reference/apsim_output.md)
  abstain cleanly when the server cannot run; the command-line path
  remains the reliable default engine.
