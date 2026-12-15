skip_if_not_installed("processx")

fake_engine <- function(...) {
  rscript <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
  uci_engine(rscript, args = normalizePath(test_path("fake_engine.R")), ...)
}

test_that("another engine gets the positions, the moves and the depth", {
  out <- analyse_positions(c(start, start, mate_in_1), depth = 7, moves = c("e4 e5", "e2e4", ""), engine = fake_engine())
  expect_named(out, columns)
  expect_equal(out$depth, c(2L, 1L, 0L))
  expect_equal(out$nodes, c(7, 7, 7))
  expect_equal(out$move, rep("e2e4", 3))
  expect_equal(lengths(out$line), rep(8, 3))
})

test_that("evaluations of another engine are turned to White's side", {
  out <- analyse_positions(c(start, start), depth = 3, moves = c("", "e4"), engine = fake_engine())
  expect_equal(out$cp, c(30L, -30L))
  mates <- analyse_positions(c(start, start), depth = 3, moves = c("", "e4"), engine = fake_engine(options = list(Score = "mate 3")))
  expect_equal(mates$mate, c(3L, -3L))
  expect_equal(mates$cp, c(NA_integer_, NA_integer_))
})

test_that("Rafflesia checks positions and moves for another engine", {
  expect_warning(
    out <- analyse_positions(c(start, "x", checkmated, stalemate, NA), moves = c("e5", "", "", "", ""), engine = fake_engine()),
    "2 of 5 positions.*Row 1: Not a legal move: e5, half move 1.*Row 2: Not a chess position"
  )
  expect_equal(out$mate, c(NA, NA, 0L, NA, NA))
  expect_equal(out$cp, c(NA, NA, NA, 0L, NA))
  expect_equal(out$depth, c(NA, NA, 0L, 0L, NA))
})

test_that("the name of another engine is its version", {
  expect_equal(engine_version(fake_engine()), "Fake engine 1.0")
})

test_that("time limits and options of every kind reach the engine, large numbers in full", {
  out <- analyse_positions(start, ms = 1e5, engine = fake_engine(options = list(Silent = FALSE, Pawns = 1e5)))
  expect_equal(out$nodes, 1e5)
  expect_equal(out$cp, 1e7L)
})

test_that("a program in the working directory is found by its name", {
  skip_on_cran()
  skip_on_os("windows")
  fake <- fake_engine()
  withr::local_dir(withr::local_tempdir())
  writeLines(c("#!/bin/sh", paste("exec", shQuote(fake$command), shQuote(fake$args))), "my-engine")
  Sys.chmod("my-engine")
  expect_equal(engine_version("my-engine"), "Fake engine 1.0")
  dir.create("no-such-engine-anywhere")
  expect_error(engine_version("no-such-engine-anywhere"), "Cannot find the engine")
})

test_that("an engine without an evaluation leaves the row missing", {
  expect_warning(out <- analyse_positions(start, depth = 2, engine = fake_engine(options = list(Silent = TRUE))), "The engine gave no evaluation")
  expect_true(is.na(out$move))
})

test_that("an engine that stops gives an error", {
  expect_error(analyse_positions(start, depth = 2, engine = fake_engine(options = list(Score = "stop"))), "stopped")
})

test_that("engines are described plainly", {
  expect_error(uci_engine(c("a", "b")), "`command` must be the path")
  expect_error(uci_engine(NA_character_), "`command` must be the path")
  expect_error(uci_engine(""), "`command` must be the path")
  expect_error(uci_engine("stockfish", options = list(64)), "`options` must be a named list")
  expect_error(uci_engine("stockfish", options = list(Hash = 1:2)), "`options` must be a named list")
  expect_error(uci_engine("stockfish", args = 1), "`args` must be a character vector")
  expect_error(analyse_positions(start, engine = 1), "`engine` must be `NULL`")
  expect_error(analyse_positions(start, engine = "no-such-engine-anywhere"), "Cannot find the engine `no-such-engine-anywhere`")
})

test_that("Stockfish finds a mate", {
  skip_on_cran()
  skip_if_not(nzchar(Sys.which("stockfish")))
  out <- analyse_positions(c(mate_in_1, "r3k3/8/8/8/8/8/5PPP/6K1 b - - 0 1"), depth = 8, engine = "stockfish")
  expect_equal(out$move, c("a1a8", "a8a1"))
  expect_equal(out$mate, c(1L, -1L))
  expect_match(engine_version("stockfish"), "^Stockfish")
})

test_that("another engine gives the last line of each depth", {
  out <- analyse_positions(c(start, start), depth = 7, moves = c("e4 e5", "e2e4"), engine = fake_engine(), by_depth = TRUE)
  expect_equal(out$by_depth[[1]]$depth, 1:2)
  expect_equal(out$by_depth[[1]]$move, c("a2a3", "e2e4"))
  expect_identical(utils::tail(out$by_depth[[1]], 1), out[1, setdiff(columns, "fen")])
  expect_equal(out$by_depth[[2]]$cp, -30L)
})
