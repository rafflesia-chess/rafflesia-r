test_that("the version is that of the engine file", {
  expect_match(engine_version(), "^\\d+\\.\\d+\\.\\d+$")
})

test_that("static evaluations use the scale of the search", {
  engine <- readLines(system.file("js", "rafflesia-net.js", package = "rafflesia"), encoding = "UTF-8")
  bridge <- readLines(system.file("js", "bridge.js", package = "rafflesia"), encoding = "UTF-8")
  expect_true(any(grepl("cp: Math.round(white * .7)", engine, fixed = TRUE)))
  expect_true(any(grepl("CP = 0.7", bridge, fixed = TRUE)))
})
