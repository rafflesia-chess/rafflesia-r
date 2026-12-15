whole <- dplyr::filter(rafflesia_games, game == 1)
opening <- dplyr::filter(whole, ply <= 4)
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

lichess_accuracy <- \(lost) ifelse(lost <= 0, 100, pmin(pmax(103.1668100711649 * exp(-0.04354415386753951 * lost) - 2.166924740191411, 0), 100))

test_that("moves get Lichess's accuracy from the win percent they lose", {
  win <- 100 * expected_score(lossy)
  expect_equal(judged(lossy)$accuracy, c(lichess_accuracy((win[1:4] - win[2:5]) * c(1, -1, 1, -1)), NA))
  expect_equal(judged(c(-1000, -3000, 0, 0, 0))$accuracy[1], 100)
  expect_equal(judged(c(0, NA, 0, 0, 0), c(NA, -2, NA, NA, NA))$accuracy[1], lichess_accuracy(50 - 100 * expected_score(-1000)))
})

test_that("the accuracy of a game is the mean of Lichess's weighted and harmonic means", {
  cp <- (seq_along(whole$fen) %% 7) * 40 - 120
  cp[50] <- NA
  win <- 100 * expected_score(cp)
  size <- 8
  windows <- c(rep(list(win[1:size]), size - 2), lapply(seq_len(length(win) - size + 1), \(i) win[i:(i + size - 1)]))
  weights <- vapply(windows, \(w) min(max(sqrt(mean((w - mean(w))^2)), 0.5), 12), numeric(1))
  mover <- rep(c(1, -1), length.out = length(win) - 1)
  accuracy <- lichess_accuracy((utils::head(win, -1) - win[-1]) * mover)
  side <- \(s) {
    i <- which(mover == s & !is.na(accuracy) & !is.na(weights))
    (sum(accuracy[i] * weights[i]) / sum(weights[i]) + length(i) / sum(1 / pmax(1, accuracy[i]))) / 2
  }
  expect_equal(game_accuracy(whole$fen, cp, NA), tibble::tibble(accuracy_white = side(1), accuracy_black = side(-1)))
  expect_lt(game_accuracy(whole$fen, cp, NA)$accuracy_white, game_accuracy(whole$fen, rep(0, length(cp)), NA)$accuracy_white)
})

test_that("a game analysed by Lichess gets the accuracy that Lichess gives", {
  # https://database.lichess.org/standard/lichess_db_standard_rated_2013-01.pgn.zst (CC0)
  cp <- c(
    NA, -16, -19, -38, 0, -70, -38, -47, -49, -56, -27, -23, -6, -5, -14, -72, -46, -243, -143, -72, -202, -66, -78, -394, 212,
    -265, -229, -734, -745, -737, -738, -1186, -1126, -1139, -1124, NA, -1265, NA, -10958, rep(NA, 8)
  )
  mate <- c(rep(NA, 35), -2, NA, -9, NA, -2, -2, -2, -2, -2, -1, -1, NA)
  expect_equal(round(game_accuracy(whole$fen[1:47], cp, mate)), tibble::tibble(accuracy_white = 65, accuracy_black = 73))
})

test_that("the accuracy of short and finished games", {
  expect_equal(game_accuracy(c(mate_in_1, checkmated), NA, c(1, 0)), tibble::tibble(accuracy_white = 100, accuracy_black = NA_real_))
  empty <- tibble::tibble(accuracy_white = NA_real_, accuracy_black = NA_real_)
  expect_equal(game_accuracy(character(), numeric(), NA), empty)
  expect_equal(game_accuracy(start, 0, NA), empty)
  expect_equal(game_accuracy(opening$fen, c(0, NA, NA, NA, NA), NA), empty)
  expect_error(game_accuracy(opening$fen, c(0, 0), NA), "Can't recycle `cp`")
  expect_error(game_accuracy(opening$fen, "0", NA), "`cp` must be a numeric vector")
  expect_error(game_accuracy(1, 0, NA), "`fen` must be a character vector")
})

test_that("games are summarised with their accuracy", {
  out <- rafflesia_games |>
    dplyr::filter(game <= 2, ply <= 20) |>
    dplyr::mutate(analyse_positions(fen, depth = 2)) |>
    dplyr::summarise(game_accuracy(fen, cp, mate), .by = game)
  expect_named(out, c("game", "accuracy_white", "accuracy_black"))
  expect_true(all(dplyr::between(c(out$accuracy_white, out$accuracy_black), 0, 100)))
})
