#' Animate a game
#'
#' Writes a game as an animated GIF on the board of [plot_position()], with
#' the pieces sliding from square to square, the squares of the last move
#' shaded and, if wanted, the marks of the moves, the evaluation bar
#' following the game and the names of the players. Animating needs ggplot2 4.0.0 or later and
#' gifski.
#'
#' @details
#' The rows of `data` are the positions of one game in the order of play,
#' such as one game from [read_pgn()] or [rafflesia_games]. The move in
#' `played` leads from each position to the next, so the animation ends with
#' the last row: the first 20 half moves of a game are the rows with `ply`
#' up to 20. Captured pieces stay until the capturing piece has arrived,
#' castling moves the rook with the king, and a pawn turns into its new
#' piece when it reaches the last rank. The mark of a move appears when the
#' piece has arrived.
#'
#' Each half move lasts `seconds`: the piece slides for 0.4 seconds, or half
#' of `seconds` if that is shorter, and the position then stands still. The
#' last position stands for two seconds more before the animation starts
#' again. GIF frames last whole hundredths of a second, and browsers slow
#' down frames of 0.01 seconds or less, so `fps` can be 10, 20, 25 or 50.
#' Each frame takes about 0.05 seconds to draw, so a game of 60 moves takes
#' about a minute at the defaults. The frames are first written to a
#' temporary folder as PNG files of about 40 KB each, some 45 MB for such a
#' game, which are removed when the GIF is written.
#'
#' @param data A data frame with the positions of one game, in the columns
#'   `fen` and `played`, as from [read_pgn()].
#' @param file The path of the GIF file to write.
#' @param score White's expected score in each position, from 0 to 1, drawn
#'   as the bar of [plot_position()]. It is evaluated in `data`, so it can be
#'   `expected_score(cp, mate, fen)` after [analyse_positions()]. `NULL`, the
#'   default, draws no bar.
#' @param mark The mark of the move played in each position, such as `mark`
#'   from [judge_moves()] or `mark_pgn` from [read_pgn()], drawn as in
#'   [plot_position()]. It is evaluated in `data`. `NULL`, the default, draws
#'   no mark.
#' @param white,black The names of the players, written below and above the
#'   board from White's side. They are evaluated in `data`, so they can be
#'   `white` and `black` from [read_pgn()], or `paste0(white, " (",
#'   white_elo, ")")` with the ratings. `NULL`, the default, writes no name.
#' @param flip If `TRUE`, the board is seen from Black's side.
#' @param seconds The time of each half move in seconds.
#' @param fps Frames per second: 10, 20, 25 or 50. More frames make the
#'   pieces slide more smoothly and take longer to draw.
#' @param size The width and height of the animation in pixels.
#' @param theme The colours of the board: `"green"` or `"purple"`, as in
#'   [plot_position()].
#' @param background The colour around the board, such as `"white"` or
#'   `"#0b110e"`. On a dark colour the score is written in the light colour
#'   of the pieces.
#'
#' @return `data`, invisibly, so that the call can end a pipe.
#'
#' @seealso [plot_position()] for one position.
#'
#' @examplesIf rlang::is_installed("ggplot2", version = "4.0.0") && rlang::is_installed("gifski")
#' file <- tempfile(fileext = ".gif")
#' rafflesia_games |>
#'   dplyr::filter(game == 1, ply <= 4) |>
#'   animate_game(file, seconds = 0.5, fps = 10, size = 240)
#' unlink(file)
#'
#' @export
animate_game <- function(data, file, score = NULL, mark = NULL, white = NULL, black = NULL, flip = FALSE,
                         seconds = 1, fps = 25, size = 480, theme = "green", background = "white") {
  check_ggplot2()
  check_theme(theme)
  rlang::check_installed("gifski", reason = "to write animations.")
  check_columns(data, c("fen", "played"))
  check_file(file)
  if ("game" %in% names(data) && dplyr::n_distinct(data$game) > 1) {
    rlang::abort(paste0("`data` must hold one game, not ", dplyr::n_distinct(data$game), "."))
  }
  if (nrow(data) == 0) {
    rlang::abort("`data` must hold at least one position.")
  }
  check_bool(flip)
  check_number(seconds, 60, least = 0.1)
  if (!rlang::is_bare_numeric(fps, n = 1) || !fps %in% c(10, 20, 25, 50)) {
    rlang::abort("`fps` must be 10, 20, 25 or 50.")
  }
  check_number(size, 2000, least = 100, whole = TRUE)
  dark <- if (is_text(background)) {
    tryCatch(is_dark(background), error = \(e) NULL)
  }
  if (is.null(dark)) {
    rlang::abort("`background` must be a colour, such as \"white\" or \"#0b110e\".")
  }
  scores <- read_scores(evaluated(rlang::enquo(score), data), nrow(data))
  marks <- read_marks(evaluated(rlang::enquo(mark), data), nrow(data))
  named <- \(name) {
    value <- evaluated(name, data)
    if (!is.null(value)) unique(as.character(value))
  }
  players <- read_players(named(rlang::enquo(white)), named(rlang::enquo(black)))
  replayed <- replay_game(data)
  frames <- slide_frames(replayed$boards, scores, seconds, fps)
  folder <- tempfile("frames")
  dir.create(folder)
  on.exit(unlink(folder, recursive = TRUE))
  ink <- if (dark) palette$green[["piece-white"]]
  drawn <- draw_frames(frames, moved_frames(frames, replayed$uci, marks), flip, size, background, ink, players, folder, theme)
  gifski::gifski(rep(drawn, frames$repeats), file, width = size, height = size, delay = 1 / fps, progress = FALSE)
  invisible(data)
}

evaluated <- function(argument, data) {
  if (!rlang::quo_is_null(argument)) rlang::eval_tidy(argument, data)
}

read_scores <- function(values, positions, call = rlang::caller_env()) {
  read_per_position(
    values, positions, \(x) is.numeric(x) && !anyNA(x) && all(x >= 0 & x <= 1), "score", "a number from 0 to 1",
    call = call
  )
}

replay_game <- function(data, call = rlang::caller_env()) {
  moves <- as.character(utils::head(data$played, -1))
  if (anyNA(moves)) {
    rlang::abort("`played` must hold the move of each position but the last.", call = call)
  }
  played <- ask_strictly("line", as.character(data$fen[1]), paste(moves, collapse = " "), call = call)
  fens <- as.character(unlist(played$fens))
  wrong <- which(position_key(fens) != position_key(data$fen))
  if (length(wrong) > 0) {
    rlang::abort(c(
      "The moves in `played` must lead from each position in `fen` to the next.",
      x = paste0("Row ", wrong[1], " is not the position after the move of row ", wrong[1] - 1, ".")
    ), call = call)
  }
  uci <- as.character(unlist(played$uci))
  list(boards = track_pieces(fens, uci), uci = uci)
}

track_pieces <- function(fens, uci) {
  boards <- purrr::map(fens, read_board)
  boards[[1]]$id <- seq_len(nrow(boards[[1]]))
  squares <- move_squares(uci)
  for (i in seq_along(uci)) {
    before <- boards[[i]]
    after <- boards[[i + 1]]
    move <- squares[i, ]
    arrived <- after$x == move$x_end & after$y == move$y_end
    castled <- abs(move$x_end - move$x) == 2 && before$piece[before$x == move$x & before$y == move$y] == "k"
    rook <- castled & after$x == (move$x + move$x_end) / 2 & after$y == move$y
    came_x <- dplyr::case_when(arrived ~ move$x, rook ~ if (move$x_end > move$x) 8L else 1L, .default = after$x)
    came_y <- dplyr::if_else(arrived, move$y, after$y)
    after$id <- before$id[match(paste(came_x, came_y), paste(before$x, before$y))]
    boards[[i + 1]] <- after
  }
  boards
}

slide_frames <- function(boards, scores, seconds, fps) {
  steps <- max(2, round(min(slide_seconds, seconds / 2) * fps))
  shares <- eased(seq_len(steps - 1) / steps)
  hold <- max(1, round(seconds * fps) - steps + 1)
  last <- length(boards)
  purrr::map(seq_len(last), \(i) {
    if (i == last) {
      return(tibble::tibble(board = boards[i], score = scores[i], repeats = hold + 2 * fps, move = i - 1, landed = TRUE))
    }
    moving <- boards[[i]] |>
      dplyr::left_join(dplyr::select(boards[[i + 1]], id, x_to = x, y_to = y), by = "id") |>
      dplyr::mutate(moving = !is.na(x_to) & (x_to != x | y_to != y)) |>
      dplyr::arrange(moving)
    tibble::tibble(
      board = c(boards[i], purrr::map(shares, \(share) {
        dplyr::mutate(moving, x = x + dplyr::coalesce(x_to - x, 0L) * share, y = y + dplyr::coalesce(y_to - y, 0L) * share)
      })),
      score = scores[i] + (scores[i + 1] - scores[i]) * c(0, shares),
      repeats = c(hold, rep(1, steps - 1)),
      move = c(i - 1, rep(i, steps - 1)),
      landed = c(TRUE, rep(FALSE, steps - 1))
    )
  }) |>
    dplyr::bind_rows()
}

moved_frames <- function(frames, uci, marks) {
  frames |>
    dplyr::mutate(frame = dplyr::row_number()) |>
    dplyr::filter(move > 0) |>
    dplyr::reframe(frame, move_squares(uci[move]), mark = dplyr::if_else(landed, marks[move], NA))
}

eased <- function(share) {
  dplyr::if_else(share < 0.5, 4 * share^3, 1 - (2 - 2 * share)^3 / 2)
}

draw_frames <- function(frames, moved, flip, size, background, ink, players, folder, theme, chunk = 10) {
  boards <- stack_frames(frames$board)
  scores <- if (!anyNA(frames$score)) tibble::tibble(frame = seq_len(nrow(frames)), score = frames$score)
  plot_of <- \(shown, moves = dplyr::filter(moved, frame %in% shown)) {
    draw_board(
      dplyr::filter(boards, frame %in% shown), flip = flip,
      score = if (!is.null(scores)) dplyr::filter(scores, frame %in% shown), players = players, moved = moves, theme = theme
    ) +
      if (!is.null(ink)) ggplot2::theme(geom = ggplot2::element_geom(ink = ink))
  }
  grDevices::png(file.path(folder, "frame%05d.png"), width = size, height = size, res = size / 5, bg = background)
  on.exit(grDevices::dev.off())
  single <- ggplot2::ggplot_build(plot_of(1, tibble::tibble(frame = 1L, move_squares("e2e4"), mark = "!")))
  numbers <- seq_len(nrow(frames))
  for (shown in split(numbers, (numbers - 1) %/% chunk)) {
    built <- ggplot2::ggplot_build(plot_of(shown) + ggplot2::facet_wrap(ggplot2::vars(frame)))
    for (panel in seq_along(shown)) {
      single@data <- panel_data(built, panel)
      grid::grid.newpage()
      grid::grid.draw(ggplot2::ggplot_gtable(single))
    }
  }
  file.path(folder, sprintf("frame%05d.png", numbers))
}

stack_frames <- function(boards) {
  dplyr::bind_rows(boards, .id = "frame") |>
    dplyr::mutate(frame = as.integer(frame))
}

panel_data <- function(built, panel) {
  purrr::map(built@data, \(layer) {
    layer <- layer[layer$PANEL == panel, , drop = FALSE]
    layer$PANEL <- factor(rep(1L, nrow(layer)))
    layer
  })
}

slide_seconds <- 0.4
