test_that("each opening is named by its own position", {
  expect_equal(dim(openings), c(3865, 5))
  expect_false(anyNA(openings))
  found <- opening_of(openings$fen)
  key <- position_key(openings$fen)
  twice <- duplicated(key) | duplicated(key, fromLast = TRUE)
  expect_equal(found$opening[!twice], openings$opening[!twice])
  expect_equal(to_uci(start_fen, openings$san), openings$uci)
})

test_that("openings are named whichever order of moves reached them", {
  nimzo <- position_after(start, c("d2d4 g8f6 c2c4 e7e6 b1c3 f8b4", "c2c4 e7e6 b1c3 g8f6 d2d4 f8b4"))
  expect_equal(opening_of(nimzo)$opening, rep("Nimzo-Indian Defense", 2))
  expect_equal(opening_of(c(start, NA, "x", mate_in_1))$eco, rep(NA_character_, 4))
  expect_named(opening_of(character()), c("eco", "opening"))
  expect_error(opening_of(1), "`fen` must be a character vector")
})

test_that("games are named by their last named position", {
  skip_if_not_installed("tidyr")
  named <- rafflesia_games |>
    dplyr::mutate(opening_of(fen)) |>
    tidyr::fill(eco, opening, .by = game) |>
    dplyr::slice_tail(n = 1, by = game)
  expect_equal(named$eco[1:2], c("C48", "C48"))
})
