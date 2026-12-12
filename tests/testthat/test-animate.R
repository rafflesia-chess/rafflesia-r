replayed <- \(moves) {
  played <- ask_engine("line", start, moves)
  track_pieces(unlist(played$fens), unlist(played$uci))
}
short_game <- dplyr::filter(rafflesia_games, game == 1, ply <= 2)
gif <- withr::local_tempfile(fileext = ".gif")
expect_gif <- function(file, size) {
  start <- readBin(file, "raw", 10)
  expect_equal(start[1:6], charToRaw("GIF89a"))
  expect_equal(readBin(start[7:10], "integer", n = 2, size = 2, endian = "little"), c(size, size))
}
id_on <- \(board, square) board$id[board$x == match(substr(square, 1, 1), letters) & board$y == as.integer(substr(square, 2, 2))]

test_that("pieces keep their names through captures, castling, en passant and promotion", {
  castling <- replayed("e4 d5 Nf3 Nc6 Bc4 Bf5 O-O Qd7 d3 O-O-O")
  first <- castling[[1]]
  last <- castling[[11]]
  expect_equal(id_on(last, "g1"), id_on(first, "e1"))
  expect_equal(id_on(last, "f1"), id_on(first, "h1"))
  expect_equal(id_on(last, "c8"), id_on(first, "e8"))
  expect_equal(id_on(last, "d8"), id_on(first, "a8"))
  passant <- replayed("e4 a6 e5 d5 exd6")
  expect_equal(id_on(passant[[6]], "d6"), id_on(passant[[1]], "e2"))
  expect_false(id_on(passant[[1]], "d7") %in% passant[[6]]$id)
  promotion <- replayed("e4 d5 exd5 c6 dxc6 Nf6 cxb7 Bg4 bxa8=Q")
  expect_equal(id_on(promotion[[10]], "a8"), id_on(promotion[[1]], "e2"))
  expect_equal(promotion[[10]]$piece[promotion[[10]]$id == id_on(promotion[[1]], "e2")], "q")
  for (board in c(castling, passant, promotion)) {
    expect_false(anyNA(board$id))
    expect_false(anyDuplicated(board$id) > 0)
  }
})

test_that("pieces slide between the positions, the moving piece on top", {
  boards <- replayed("e4 d5 exd5")
  frames <- slide_frames(boards, c(0.5, 0.6, 0.4, 0.7), seconds = 1, fps = 25)
  expect_equal(nrow(frames), 3 * 10 + 1)
  expect_equal(frames$move, c(0, rep(1, 9), 1, rep(2, 9), 2, rep(3, 9), 3))
  expect_equal(which(frames$landed), c(1, 11, 21, 31))
  expect_equal(sum(frames$repeats), 3 * 25 + 25 - 9 + 50)
  expect_equal(frames$board[c(1, 11, 21, 31)], boards)
  middle <- frames$board[[26]]
  mover <- utils::tail(middle, 1)
  expect_equal(mover$id, id_on(boards[[1]], "e2"))
  expect_gt(mover$x, 4)
  expect_lt(mover$x, 5)
  expect_true(id_on(boards[[3]], "d5") %in% middle$id)
  expect_true(all(diff(frames$score[22:30]) > 0))
  expect_true(all(is.na(slide_frames(boards, rep(NA_real_, 4), 1, 25)$score)))
})

test_that("each move is shaded while it is played and marked once it has arrived", {
  frames <- slide_frames(replayed("e4 d5 exd5"), rep(NA, 4), seconds = 1, fps = 25)
  moved <- moved_frames(frames, c("e2e4", "d7d5", "e4d5"), c("?", NA, "!!", NA))
  expect_equal(moved$frame, 2:31)
  expect_equal(moved$x_end[moved$frame %in% 22:31], rep(4, 10))
  expect_equal(moved$frame[!is.na(moved$mark)], c(11, 31))
  expect_equal(moved$mark[!is.na(moved$mark)], c("?", "!!"))
})

test_that("a panel of frames drawn together holds the data of the frame drawn alone", {
  skip_if_not_installed("ggplot2", ggplot2_version)
  boards <- replayed("e4 e5")
  both <- stack_frames(boards[2:3])
  moved <- tibble::tibble(frame = 1:2, move_squares(c("e2e4", "e7e5")), mark = c(NA, "?!"))
  together <- draw_board(both, flip = TRUE, score = tibble::tibble(frame = 1:2, score = c(0.3, 0.6)), moved = moved) +
    ggplot2::facet_wrap(ggplot2::vars(frame))
  alone <- ggplot2::ggplot_build(
    draw_board(boards[[3]], flip = TRUE, score = tibble::tibble(score = 0.6), moved = moved[2, -1])
  )
  panel <- panel_data(ggplot2::ggplot_build(together), 2)
  expect_length(panel, length(alone@data))
  for (layer in seq_along(panel)) {
    shown <- c("x", "y", "fill", "xmin", "xmax", "ymin", "ymax", "label")
    expect_equal(
      panel[[layer]][intersect(shown, names(panel[[layer]]))],
      alone@data[[layer]][intersect(shown, names(alone@data[[layer]]))],
      ignore_attr = TRUE
    )
  }
})

test_that("a game is written as a GIF", {
  skip_if_not_installed("ggplot2", ggplot2_version)
  skip_if_not_installed("gifski")
  file <- gif
  game <- short_game
  expect_invisible(animate_game(game, file, score = c(0.5, 0.6, 0.4), seconds = 0.2, fps = 10, size = 120))
  expect_gif(file, 120)
  animate_game(game, file, mark = c("??", "!", NA), seconds = 0.2, fps = 10, size = 140)
  expect_gif(file, 140)
  animate_game(game[1, ], file, white = "Gukesh D", black = opening, flip = TRUE, background = "black", size = 160)
  expect_gif(file, 160)
})

test_that("wrong arguments give plain errors", {
  skip_if_not_installed("ggplot2", ggplot2_version)
  skip_if_not_installed("gifski")
  game <- short_game
  file <- gif
  expect_error(animate_game(game["fen"], file), "`data` must be a data frame with the columns `fen` and `played`")
  expect_error(animate_game(dplyr::filter(rafflesia_games, game <= 2), file), "`data` must hold one game, not 2")
  expect_error(animate_game(game[0, ], file), "at least one position")
  expect_error(animate_game(game, 1), "`file` must be the path")
  expect_error(animate_game(dplyr::mutate(game, played = c("e2e5", "e7e5", NA)), file), "Not a legal move: e2e5")
  expect_error(animate_game(dplyr::mutate(game, played = c(NA, "e7e5", NA)), file), "each position but the last")
  expect_error(animate_game(dplyr::mutate(game, fen = c(fen[1], start, fen[3])), file), "Row 2 is not the position")
  expect_error(animate_game(dplyr::mutate(game[1, ], fen = NA), file), "`fen` must hold each position")
  expect_error(animate_game(game, file, score = 2), "`score` must be a number from 0 to 1 for each position")
  expect_error(animate_game(game, file, fps = 30), "`fps` must be `10`, `20`, `25` or `50`", fixed = TRUE)
  expect_error(animate_game(game, file, background = "no colour"), "`background` must be a colour")
  expect_error(animate_game(game, file, flip = "yes"), "`flip` must be `TRUE` or `FALSE`")
  expect_error(animate_game(game, file, seconds = 0), "`seconds` must be one number")
  expect_error(animate_game(game, file, white = ply), "`white` must be one name")
  expect_error(
    animate_game(game, file, mark = "?"), "`mark` must be one of `!!`, `!`, `!?`, `?!`, `?` or `??`, or `NA` for each position.",
    fixed = TRUE
  )
  expect_error(animate_game(game, file, mark = c("?", "x", NA)), "`mark` must be one of")
})
