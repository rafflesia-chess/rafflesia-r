opening <- dplyr::filter(rafflesia_games, game == 1, ply <= 4)
judged <- \(cp, mate = NA, best = NULL, data = opening) judge_moves(data$fen, data$played, cp, mate, best)
lossy <- c(0, -60, 100, -400, -400)

test_that("moves are marked by the expected score they lose for their side", {
  found <- judged(lossy)
  score <- expected_score(lossy)
  expect_equal(found$lost, c(score[1] - score[2], score[3] - score[2], score[3] - score[4], 0, NA))
  expect_equal(found$mark, c("?!", "?", "??", NA, NA))
  expect_equal(judged(c(0, 0, 0, NA, 0), c(NA, NA, NA, -2, NA))$mark, c(NA, NA, "??", "??", NA))
})

test_that("the engine's best move is not marked", {
  expect_equal(judged(lossy, best = c(NA, opening$played[2], "a2a3", NA, NA))$mark, c("?!", NA, "??", NA, NA))
  expect_equal(judged(lossy, best = c(NA, opening$san[2], NA, NA, NA))$mark[2], "?")
})

test_that("moves are judged only against the position after them", {
  two <- dplyr::filter(rafflesia_games, game <= 2, ply <= 2)
  expect_equal(judged(c(0, -60, 100, 0, -60, 100), data = two)$mark, c("?!", "?", NA, "?!", "?", NA))
  whole <- dplyr::filter(rafflesia_games, game == 1)
  expect_true(is.na(utils::tail(judged(rep(0, nrow(whole)), data = whole), 1)$lost))
})

test_that("wrong arguments give plain errors", {
  expect_error(judged(c(0, 0)), "Can't recycle `cp`")
  expect_error(judged(rep(0, 5), best = "e2e4"), "`fen`, `played` and `best` must have one value for each position")
  expect_error(judge_moves(opening$fen, 1:5, rep(0, 5), NA), "`played` must be a character vector")
  expect_warning(
    found <- judge_moves(opening$fen, c("e2e5", opening$played[-1]), rep(0, 5), NA),
    "Not a legal move: e2e5"
  )
  expect_true(is.na(found$lost[1]))
})
