test_that("positions give one row each with the same columns", {
  out <- analyse_positions(c(start, mate_in_1), depth = 4)
  expect_s3_class(out, "tbl_df")
  expect_named(out, columns)
  expect_equal(out$fen, c(start, mate_in_1))
  expect_equal(out$depth[1], 4L)
  expect_type(out$cp, "integer")
  expect_equal(purrr::map_chr(out$line, 1), out$move)
})

test_that("mates are counted from White's side", {
  out <- analyse_positions(c(mate_in_1, "r3k3/8/8/8/8/8/5PPP/6K1 b - - 0 1"), depth = 4)
  expect_equal(out$move, c("a1a8", "a8a1"))
  expect_equal(out$mate, c(1L, -1L))
  expect_equal(out$cp, c(NA_integer_, NA_integer_))
  expect_equal(out$line, list("a1a8", "a8a1"))
})

test_that("evaluations are positive when White is better, whoever is to move", {
  fens <- paste("3qk3/8/8/8/8/8/8/Q2RK3", c("w", "b"), "- - 0 1")
  expect_true(all(analyse_positions(paste("4k3/pppp4/8/8/8/8/PPPP4/3QK3", c("w", "b"), "- - 0 1"), depth = 3)$cp > 300))
  expect_true(all(evaluate_positions(fens)$cp_static > 100))
})

test_that("finished games have no move", {
  out <- analyse_positions(c(checkmated, stalemate), depth = 3)
  expect_equal(out$move, c(NA_character_, NA_character_))
  expect_equal(out$mate, c(0L, NA))
  expect_equal(out$cp, c(NA, 0L))
  expect_equal(out$depth, c(0L, 0L))
  expect_equal(out$line, list(character(), character()))
})

test_that("finished games are recognised after moves too", {
  out <- analyse_positions(c(start, "7k/8/6K1/8/5Q2/8/8/8 w - - 0 1"), depth = 3, moves = c("f2f3 e7e5 g2g4 d8h4", "f4f7"))
  expect_equal(out$mate, c(0L, NA))
  expect_equal(out$cp, c(NA, 0L))
})

test_that("a position gets the same result wherever it stands", {
  fens <- rafflesia_games$fen[c(20, 120, 220)]
  together <- analyse_positions(fens, depth = 6)
  expect_identical(analyse_positions(rev(fens), depth = 6)[3:1, ], together)
  expect_identical(purrr::list_rbind(purrr::map(fens, \(f) analyse_positions(f, depth = 6))), together)
})

test_that("repeated positions are searched once and keep their rows", {
  asked <- 0
  local_mocked_bindings(ask_engine = function(order, ...) {
    asked <<- asked + 1
    list(error = if (..1 == "x") "Not a chess position", fen = ..1, cp = 1, line = "e2e4", depth = 1, nodes = 1)
  })
  expect_warning(out <- analyse_positions(c(start, "x", start, "x", start), depth = 1), "2 of 5 positions.*Row 2.*Row 4")
  expect_equal(asked, 2)
  expect_equal(out$fen, c(start, "x", start, "x", start))
  expect_equal(is.na(out$move), c(FALSE, TRUE, FALSE, TRUE, FALSE))
  asked <- 0
  position_after(start, c("e2e4", "d2d4", "e2e4"))
  expect_equal(asked, 2)
})

test_that("the default depth is 10 and gives way to a time limit", {
  expect_equal(analyse_positions(start)$depth, 10L)
  out <- analyse_positions(start, ms = 1)
  expect_false(is.na(out$move))
  expect_lt(out$depth, 60L)
  expect_lte(analyse_positions(start, depth = 2, ms = 10000)$depth, 2L)
  expect_identical(analyse_positions(start, depth = 8, ms = Inf), analyse_positions(start, depth = 8))
})

test_that("moves can be strings or lists and are combined with one position", {
  moves <- list(c("e2e4", "e7e5"), "d2d4", character(), NULL)
  out <- analyse_positions(start, depth = 3, moves = moves)
  expect_equal(nrow(out), 4)
  expect_identical(out, analyse_positions(rep(start, 4), depth = 3, moves = c("e2e4 e7e5", " d2d4 ", "", "")))
  expect_identical(out[3, ], analyse_positions(start, depth = 3))
})

test_that("repetitions in the moves are seen", {
  queen_up <- "6k1/5ppp/8/8/8/8/q4PPP/3R2K1 b - - 0 1"
  shuffle <- strrep("a2a3 d1b1 a3a2 b1d1 ", 2)
  alone <- analyse_positions(queen_up, depth = 4)
  expect_false(identical(alone$nodes, analyse_positions(queen_up, depth = 4, moves = shuffle)$nodes))
})

test_that("unreadable positions are missing, with one warning that names them", {
  fens <- c(start, "nonsense", NA, "8/8/8/8/8/8/8/8 w - - 0 1", "")
  expect_warning(out <- analyse_positions(fens, depth = 2), "3 of 5 positions.*Row 2: Not a chess position.*Row 4.*Row 5")
  expect_equal(is.na(out$move), c(FALSE, TRUE, TRUE, TRUE, TRUE))
  expect_equal(out$line[2:5], rep(list(NA_character_), 4))
  expect_equal(out$fen, fens)
  expect_warning(flat <- evaluate_positions(fens), "3 of 5")
  expect_equal(is.na(flat$cp_static), is.na(out$move))
})

test_that("illegal moves are named and missing moves are missing", {
  expect_warning(out <- analyse_positions(start, depth = 2, moves = c("e2e5", "e2e4", NA)), "Row 1: Not a legal move: e2e5")
  expect_equal(is.na(out$move), c(TRUE, FALSE, TRUE))
})

test_that("long lists of unreadable positions are cut", {
  expect_warning(evaluate_positions(rep("x", 1000)), "1000 of 1000 positions.*Row 5.*The other rows are 6, 7")
  message <- tryCatch(evaluate_positions(strrep("\u265e", 1e5)), warning = conditionMessage)
  expect_lt(nchar(message), 300)
})

test_that("empty and missing input keep the columns", {
  full <- analyse_positions(start, depth = 1)
  expect_identical(analyse_positions(character()), full[0, ])
  expect_named(analyse_positions(character(), moves = character()), columns)
  expect_silent(out <- analyse_positions(c(NA, NA)))
  expect_identical(out[0, ], full[0, ])
  expect_equal(dim(evaluate_positions(character())), c(0, 2))
})

test_that("factors, names, spaces and short positions are read", {
  short <- "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq -"
  out <- analyse_positions(c(a = short, b = paste0(" ", start, "\n")), depth = 3)
  expect_equal(out$move[1], out$move[2])
  expect_null(names(out$fen))
  expect_identical(analyse_positions(factor(start), depth = 3), analyse_positions(start, depth = 3))
})

test_that("results can be added to a table", {
  out <- rafflesia_games |>
    dplyr::slice_head(n = 2, by = game) |>
    dplyr::mutate(analyse_positions(fen, depth = 1), evaluate_positions(fen))
  expect_named(out, c(names(rafflesia_games), setdiff(columns, "fen"), "cp_static"))
})

test_that("wrong arguments give plain errors", {
  expect_error(analyse_positions(1), "`fen` must be a character vector, not an object of class numeric")
  expect_error(analyse_positions(rafflesia_games), "not a data frame")
  expect_error(analyse_positions(NULL), "`fen` must be a character vector")
  expect_error(analyse_positions(start, depth = 0), "`depth` must be one whole number from 1 to 60")
  expect_error(analyse_positions(start, depth = 2.5), "`depth` must be one whole number")
  expect_error(analyse_positions(start, depth = Inf), "`depth` must be one whole number")
  expect_error(analyse_positions(start, depth = c(1, 2)), "`depth` must be one whole number")
  expect_error(analyse_positions(start, ms = -1), "`ms` must be one number of at least 1")
  expect_error(analyse_positions(start, ms = "1"), "`ms` must be one number")
  expect_error(analyse_positions(start, ms = NA_real_), "`ms` must be one number")
  expect_error(analyse_positions(start, moves = 1), "`moves` must be a character vector")
  expect_error(analyse_positions(start, moves = list(1)), "`moves` must be a character vector")
  expect_error(analyse_positions(c(start, start, start), moves = c("e2e4", "e7e5")), "3 positions and 2 sequences of moves")
})

test_that("expected scores run from Black's win to White's", {
  expect_equal(expected_score(c(-200, 0, 200)), c(1 - expected_score(200), 0.5, 0.676), tolerance = 0.001)
  expect_equal(expected_score(c(10, NA, 10), mate = c(NA, 3, -1)), c(expected_score(10), 1, 0))
  expect_equal(expected_score(NA, 0, c(checkmated, white_checkmated)), c(1, 0))
  expect_equal(expected_score(c(NA, 0), NA), c(NA, 0.5))
  expect_equal(expected_score(integer()), numeric())
  found <- analyse_positions(c(mate_in_1, checkmated, white_checkmated, stalemate), depth = 2)
  expect_equal(expected_score(found$cp, found$mate, found$fen), c(1, 1, 0, 0.5))
})

test_that("expected scores need the side to move only for checkmate", {
  expect_no_error(expected_score(c(0, NA), c(NA, 2)))
  expect_error(expected_score(NA, 0), "`fen` is needed where `mate` is 0")
  expect_error(expected_score("1"), "`cp` must be a numeric vector, not an object of class character")
  expect_error(expected_score(1, mate = "1"), "`mate` must be a numeric vector")
  expect_error(expected_score(1:3, mate = 1:2), "recycle")
})

test_that("moves can be written in SAN", {
  expect_identical(
    analyse_positions(start, depth = 3, moves = c("e4 e5 Nf3", "d4")),
    analyse_positions(start, depth = 3, moves = c("e2e4 e7e5 g1f3", "d2d4"))
  )
})

test_that("the results of each depth can be added", {
  fens <- c(start, mate_in_1, checkmated, "x", NA)
  expect_warning(deep <- analyse_positions(fens, depth = 5, by_depth = TRUE), "1 of 5")
  plain <- suppressWarnings(analyse_positions(fens, depth = 5))
  expect_identical(deep[names(plain)], plain)
  expect_equal(deep$by_depth[[1]]$depth, 1:5)
  expect_identical(utils::tail(deep$by_depth[[1]], 1), plain[1, -1])
  expect_equal(nrow(deep$by_depth[[2]]), 1)
  expect_identical(deep$by_depth[[3]], plain[0, -1])
  expect_null(deep$by_depth[[4]])
  expect_lte(max(analyse_positions(start, ms = 50, by_depth = TRUE)$by_depth[[1]]$depth), 60)
  expect_error(analyse_positions(start, by_depth = NA), "`by_depth` must be `TRUE` or `FALSE`")
})
