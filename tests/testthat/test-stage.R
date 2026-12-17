# The simulator runs on a copy of the file in a scratch directory. Names of
# other files, given relative to the original, must still be found from there.

# A project folder with a weather file and one .apsimx that names it as `name`
# (written into the JSON as given, quotes and escapes included).
weather_project <- function(name, extra = "") {
  dir <- tempfile("project ")
  dir.create(file.path(dir, "met"), recursive = TRUE)
  writeLines("weather", file.path(dir, "met", "Dalby.met"))
  writeLines("obs", file.path(dir, "obs.csv"))
  file <- file.path(dir, "own.apsimx")
  writeLines(paste0(
    '{"$type":"Models.Core.Simulations, Models","Name":"obs.csv",',
    '"Children":[{"$type":"Models.Climate.Weather, Models",',
    '"FileName": ', name, ',"Children":[]}', extra, ']}'), file)
  file
}

staged_json <- function(file) {
  dest <- tempfile(fileext = ".apsimx")
  expect_true(apsimR:::.apsim_stage(file, dest))
  jsonlite::read_json(dest)
}

real <- function(p) normalizePath(p, winslash = "/", mustWork = FALSE)

test_that("relative names become the absolute path of the same file", {
  for (name in c('"met/Dalby.met"', '"met\\\\Dalby.met"', '"./met/Dalby.met"')) {
    file <- weather_project(name)
    got <- staged_json(file)$Children[[1L]]$FileName
    expect_true(file.exists(got))
    expect_identical(real(got),
                     real(file.path(dirname(file), "met", "Dalby.met")))
  }
})

test_that("a weather file named without its ending is found too", {
  file <- weather_project('"met/Dalby"')
  got <- staged_json(file)$Children[[1L]]$FileName
  expect_identical(real(paste0(got, ".met")),
                   real(file.path(dirname(file), "met", "Dalby.met")))
})

test_that("lists of names change, node names and other strings do not", {
  code <- paste0(',{"$type":"Models.Manager, Models","Name":"M","Code":',
                 '"x = \\"met/Dalby.met\\"; // it\'s\\r\\n","obs.csv":"1.5"},',
                 '{"$type":"Models.ExcelInput, Models","Name":"in",',
                 '"FileNames":["obs.csv","gone.csv"]}')
  file <- weather_project('"met/Dalby.met"', code)
  got <- staged_json(file)
  before <- jsonlite::read_json(file)
  expect_identical(got$Name, "obs.csv")
  expect_identical(got$Children[[2L]], before$Children[[2L]])
  expect_identical(real(got$Children[[3L]]$FileNames[[1L]]),
                   real(file.path(dirname(file), "obs.csv")))
  expect_identical(got$Children[[3L]]$FileNames[[2L]], "gone.csv")
})

test_that("a file that names nothing beside it is copied byte for byte", {
  for (name in c('"%root%/Examples/WeatherFiles/Dalby.met"', '"met/Gone.met"',
                 '"/data/met/Dalby.met"', '"C:\\\\met\\\\Dalby.met"')) {
    file <- weather_project(name)
    dest <- tempfile(fileext = ".apsimx")
    expect_true(apsimR:::.apsim_stage(file, dest))
    expect_identical(unname(tools::md5sum(dest)), unname(tools::md5sum(file)))
  }
})

test_that("text in other alphabets survives the change", {
  file <- weather_project('"met/Dalby.met"',
                          ',{"Name":"Caf\u00e9","Notes":"30 \u00b0C \\u00b5g"}')
  got <- staged_json(file)
  expect_identical(got$Children[[2L]],
                   jsonlite::read_json(file)$Children[[2L]])
})

test_that("runs, forward runs and edits all see the weather file", {
  on.exit(apsim_configure(), add = TRUE)
  seen <- new.env()
  look <- function(work) {
    name <- jsonlite::read_json(work)$Children[[1L]]$FileName
    old <- setwd(dirname(work))
    on.exit(setwd(old))
    seen$found <- c(seen$found, file.exists(name))
    write_datastore(db_path(work), list(Report = data.frame(Yield = 1)))
    "Finished"
  }
  local_fake_simulator(
    run = function(work, extra) look(work),
    apply = function(cfg, work) {
      look(work)
      if (any(grepl("^save ", readLines(cfg)))) {
        file.copy(work, file.path(dirname(work), "apsimR_edited.apsimx"))
      }
      "Finished"
    })
  file <- weather_project('"met/Dalby.met"')
  before <- tools::md5sum(file)
  apsim_predict(file)
  apsim_forward_model(file, "N", output = "Yield")(matrix(c(1, 2), ncol = 1L))
  edited <- apsim_edit(apsim_sim(file), c("[X].p" = "1"))
  expect_identical(seen$found, rep(TRUE, 4L))
  expect_true(file.exists(edited@json$Children[[1L]]$FileName))
  expect_identical(tools::md5sum(file), before)
})
