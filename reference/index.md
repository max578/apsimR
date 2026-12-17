# Package index

## Simulation files

Read an .apsimx file, list its simulations, change values in it, and
write it back.

- [`apsim_sim()`](https://max578.github.io/apsimR/reference/apsim_sim.md)
  :

  Read a simulation file (`.apsimx`)

- [`apsim_simulations()`](https://max578.github.io/apsimR/reference/apsim_simulations.md)
  :

  List the simulation names in an `apsim_sim`

- [`apsim_write()`](https://max578.github.io/apsimR/reference/apsim_write.md)
  :

  Write an `apsim_sim` back to an `.apsimx` file

- [`apsim_edit()`](https://max578.github.io/apsimR/reference/apsim_edit.md)
  :

  Apply `[Node].Property = value` edits through APSIM's validator

## Run and predict

Run the simulator, build a design of parameter values, and read the
output.

- [`apsim_predict()`](https://max578.github.io/apsimR/reference/apsim_predict.md)
  : Run a simulation file and return its report
- [`apsim_design()`](https://max578.github.io/apsimR/reference/apsim_design.md)
  : Choose the parameter settings to run
- [`apsim_read()`](https://max578.github.io/apsimR/reference/apsim_read.md)
  : Read a report from an APSIM DataStore
- [`apsim_reports()`](https://max578.github.io/apsimR/reference/apsim_reports.md)
  : List the report tables in an APSIM DataStore

## Calibrate and estimate

Find the parameters that match observations, as one estimate or as an
ensemble, and fit a response curve to simulated output.

- [`apsim_calibrate()`](https://max578.github.io/apsimR/reference/apsim_calibrate.md)
  : Calibrate APSIM parameters against observations
- [`apsim_estimate()`](https://max578.github.io/apsimR/reference/apsim_estimate.md)
  : Fit a response curve to simulated output

## Sensitivity and emulation

See which parameters matter (Morris, Sobol), and replace the simulator
by a fast Gaussian-process emulator with leave-one-out checks.

- [`apsim_sensitivity()`](https://max578.github.io/apsimR/reference/apsim_sensitivity.md)
  : Global sensitivity analysis of an APSIM output
- [`apsim_emulate()`](https://max578.github.io/apsimR/reference/apsim_emulate.md)
  : Emulate an expensive APSIM output with a Gaussian-process surrogate
- [`apsim_forward_model()`](https://max578.github.io/apsimR/reference/apsim_forward_model.md)
  : Build an APSIM forward model

## Validate

Compare simulated with observed values, in numbers and in a plot.

- [`apsim_validate()`](https://max578.github.io/apsimR/reference/apsim_validate.md)
  : Validate simulated output against observations
- [`apsim_validation_plot()`](https://max578.github.io/apsimR/reference/apsim_validation_plot.md)
  : Plot observed against predicted for a validation manifest

## Data with a known treatment effect

Simulate each unit with and without the treatment, to test methods of
causal inference against the true effect.

- [`apsim_ground_truth()`](https://max578.github.io/apsimR/reference/apsim_ground_truth.md)
  : Simulate data in which the true treatment effect is known

## Results, and passing them on

The result object, and its conversion for other packages.

- [`apsim_manifest()`](https://max578.github.io/apsimR/reference/apsim_manifest.md)
  : The result of an apsimR analysis
- [`as_pesto_manifest()`](https://max578.github.io/apsimR/reference/as_pesto_manifest.md)
  : Convert a calibration to a PESTO result
- [`orchestra_manifest`](https://max578.github.io/apsimR/reference/orchestra_manifest.md)
  : The common result format of the Crop Analytics Orchestra
- [`as_orchestra_manifest()`](https://max578.github.io/apsimR/reference/as_orchestra_manifest.md)
  : Convert an apsimR result to the common result format
- [`verify_manifest()`](https://max578.github.io/apsimR/reference/verify_manifest.md)
  : Check that a result has not been changed
- [`manifest_summary()`](https://max578.github.io/apsimR/reference/manifest_summary.md)
  : Summary of a result in one word and a few numbers

## The installed simulator

Find and configure APSIM; what functions return when it cannot run.

- [`apsim_available()`](https://max578.github.io/apsimR/reference/apsim_available.md)
  : Is the APSIM simulator available?
- [`apsim_version()`](https://max578.github.io/apsimR/reference/apsim_version.md)
  : Installed APSIM version string
- [`apsim_configure()`](https://max578.github.io/apsimR/reference/apsim_configure.md)
  : Configure the APSIM runtime explicitly
- [`apsim_example()`](https://max578.github.io/apsimR/reference/apsim_example.md)
  : Path to an installed APSIM example simulation
- [`apsim_server()`](https://max578.github.io/apsimR/reference/apsim_server.md)
  : Start an APSIM server for one simulation file
- [`apsim_run()`](https://max578.github.io/apsimR/reference/apsim_run.md)
  : Run the server's in-memory simulation, optionally with modified
  parameters
- [`apsim_output()`](https://max578.github.io/apsimR/reference/apsim_output.md)
  : Read a report from the server after a run
- [`apsim_abstention()`](https://max578.github.io/apsimR/reference/apsim_abstention.md)
  : The result when APSIM could not be run
- [`is_apsim_abstention()`](https://max578.github.io/apsimR/reference/is_apsim_abstention.md)
  : Is an object an apsimR abstention?

## Assumptions about APSIM

The names inside APSIM that the package relies on, and when each was
last checked.

- [`apsim_external_facts()`](https://max578.github.io/apsimR/reference/apsim_external_facts.md)
  : What apsimR assumes about APSIM
- [`apsim_fact_status()`](https://max578.github.io/apsimR/reference/apsim_fact_status.md)
  : How many of apsimR's assumptions about APSIM were checked

## Package

- [`apsimR`](https://max578.github.io/apsimR/reference/apsimR-package.md)
  [`apsimR-package`](https://max578.github.io/apsimR/reference/apsimR-package.md)
  : apsimR: Run 'APSIM' Next Generation and Analyse Its Output
