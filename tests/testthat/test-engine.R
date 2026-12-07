test_that("the version is that of the engine file", {
  expect_match(engine_version(), "^\\d+\\.\\d+\\.\\d+$")
})

test_that("static evaluations use the scale of the search", {
  engine <- readLines(system.file("js", "rafflesia.js", package = "rafflesia"), encoding = "UTF-8")
  bridge <- readLines(system.file("js", "bridge.js", package = "rafflesia"), encoding = "UTF-8")
  expect_true(any(grepl("cp: Math.round(white * .7)", engine, fixed = TRUE)))
  expect_true(any(grepl("CP = 0.7", bridge, fixed = TRUE)))
})

test_that("positions after moves follow the rules", {
  expect_equal(position_after(start, "e2e4"), "rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1")
  expect_equal(
    position_after(start, "e2e4 a7a6 e4e5 d7d5"),
    "rnbqkbnr/1pp1pppp/p7/3pP3/8/8/PPPP1PPP/RNBQKBNR w KQkq d6 0 3"
  )
  expect_equal(
    position_after(start, "e2e4 a7a6 e4e5 d7d5 e5d6"),
    "rnbqkbnr/1pp1pppp/p2P4/8/8/8/PPPP1PPP/RNBQKBNR b KQkq - 0 3"
  )
  castles <- "r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1"
  expect_equal(position_after(castles, "e1g1 e8c8"), "2kr3r/8/8/8/8/8/8/R4RK1 w - - 2 2")
  expect_equal(position_after(castles, "e1c1 e8g8"), "r4rk1/8/8/8/8/8/8/2KR3R w - - 2 2")
  expect_equal(position_after(castles, "h1h8"), "r3k2R/8/8/8/8/8/8/R3K3 b Qq - 0 1")
  expect_equal(position_after("4k3/P7/8/8/8/8/p7/4K3 w - - 5 9", "a7a8q a2a1n"), "Q3k3/8/8/8/8/8/8/n3K3 w - - 0 10")
})

test_that("the example games follow from their moves", {
  games <- rafflesia_games |>
    dplyr::summarise(
      final = dplyr::last(fen), played = paste(stats::na.omit(played), collapse = " "), rows = dplyr::n(), .by = game
    )
  expect_equal(nrow(games), 24)
  expect_equal(position_after(start, games$played), games$final)
  expect_silent(checked <- analyse_positions(start, depth = 1, moves = games$played))
  expect_equal(checked$mate %in% 0, rafflesia_games$result[cumsum(games$rows)] != "1/2-1/2")
})

test_that("moves are played as written, one sequence for each position", {
  expect_equal(
    position_after(start, c("e2e4", "e2e4 e7e5", "")),
    c(
      "rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1",
      "rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2",
      start
    )
  )
  expect_equal(position_after(start, "e1e3"), "rnbqkbnr/pppppppp/8/8/8/4K3/PPPPPPPP/RNBQ1BNR b kq - 1 1")
  expect_equal(position_after(c(start, NA), list(c("e2e4", "e7e5"), "e2e4"))[2], NA_character_)
})

test_that("unreadable positions and moves give NA with one warning", {
  expect_warning(
    found <- position_after(c(start, "8/8 w - -", start, start), c("e2e4", "e2e4", "e2e9", "e3e4")),
    "3 of 4 positions"
  )
  expect_equal(is.na(found), c(FALSE, TRUE, TRUE, TRUE))
  expect_error(position_after(c(start, start), c("e2e4", "d2d4", "c2c4")), "one element for each position")
  expect_error(position_after(start, 1), "must be a character vector")
})
