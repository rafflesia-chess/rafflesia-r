#' Analyse chess positions
#'
#' Searches each position with 'Rafflesia' and returns the best move, the
#' evaluation and the line of play the engine expects.
#'
#' @details
#' With `depth` alone, the engine forgets everything between positions and
#' always searches equally far. A position then gets the same result on
#' every computer, wherever it stands in the data. With `ms`, the result
#' depends on the speed of the computer. The engine can stop before `ms` is
#' over when the best move is clear.
#'
#' Each additional half move takes longer than the one before.
#' Try a few rows first to see how long your data will take.
#'
#' A position without legal moves has `NA` as `move`, an empty `line` and a
#' `depth` of 0. Its `mate` is 0 when the side to move is checkmated, and its
#' `cp` is 0 when it is stalemate.
#'
#' Missing positions give a row of missing values. Positions that cannot be
#' read, and positions with an illegal move in `moves`, do the same with one
#' warning that names the rows.
#'
#' @param fen A character vector of positions in Forsyth-Edwards Notation.
#'   The last two fields, which count moves, can be left out.
#' @param depth The depth of the search in half moves, from 1 to 60. The
#'   default is 10, or 60 when `ms` is given.
#' @param ms The most time to think about each position, in milliseconds.
#'   `NULL`, the default, sets no limit.
#' @param moves The moves played since each position, so that the engine
#'   analyses the position after them and sees repetitions. Either a character
#'   vector with the moves of one position in each string, such as
#'   `"e2e4 e7e5"`, or a list of character vectors, such as
#'   `list(c("e2e4", "e7e5"))`. One position can be combined with several
#'   sequences of moves.
#'
#' @return A tibble with one row per position, in the order of `fen`:
#' \describe{
#'   \item{fen}{The position as given.}
#'   \item{move}{The best move, as the square it starts from and the square
#'     it goes to, such as `"e2e4"`. A promotion ends in the letter of the new
#'     piece, such as `"e7e8q"`, and castling is the move of the king.}
#'   \item{cp}{The evaluation in hundredths of a pawn, positive when White is
#'     better. `NA` when a mate was found.}
#'   \item{mate}{The number of moves to mate, positive when White mates and
#'     negative when Black mates. `NA` when no mate was found.}
#'   \item{depth}{The depth reached, in half moves. It is lower than asked for
#'     when a mate was found or the time was over.}
#'   \item{nodes}{The number of positions searched.}
#'   \item{line}{A list of character vectors with the best moves for both
#'     sides, at most eight, starting with `move`.}
#' }
#'
#' @seealso [evaluate_positions()] for an evaluation without search and
#'   [plot_position()] to draw a position.
#'
#' @examples
#' analyse_positions(c(
#'   "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3",
#'   "6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1"
#' ), depth = 6)
#'
#' rafflesia_games |>
#'   dplyr::filter(game == 1, ply <= 12) |>
#'   dplyr::mutate(analyse_positions(fen, depth = 4))
#'
#' @export
analyse_positions <- function(fen, depth = if (is.null(ms)) 10 else 60, ms = NULL, moves = NULL) {
  check_number(ms, Inf, optional = TRUE)
  check_number(depth, 60, whole = TRUE)
  ask_each(
    with_moves(fen, moves %||% ""), "analyse", depth, if (is.null(ms) || is.infinite(ms)) 0 else ms,
    as_row = \(found) {
      line <- stringr::str_split_1(found$line, " ")
      line <- line[line != ""]
      tibble::tibble(
        move = line[1],
        cp = as.integer(found$cp %||% NA),
        mate = as.integer(found$mate %||% NA),
        depth = as.integer(found$depth),
        nodes = as.numeric(found$nodes),
        line = list(line)
      )
    },
    missing = tibble::tibble(
      move = NA_character_, cp = NA_integer_, mate = NA_integer_, depth = NA_integer_, nodes = NA_real_,
      line = list(NA_character_)
    )
  )
}

#' Evaluate chess positions without search
#'
#' Gives the engine's judgement of the pieces on the board, without looking
#' at any move. It is much faster than [analyse_positions()], but it does not
#' see that a piece can be taken or that mate is near, so it is only
#' meaningful for quiet positions.
#'
#' @inheritParams analyse_positions
#'
#' @return A tibble with one row per position, in the order of `fen`:
#' \describe{
#'   \item{fen}{The position as given.}
#'   \item{cp_static}{The evaluation in hundredths of a pawn, positive when
#'     White is better, on the same scale as `cp` in [analyse_positions()].}
#' }
#' Missing positions give `NA`, and positions that cannot be read do the same
#' with one warning that names the rows.
#'
#' @examples
#' evaluate_positions("rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1")
#'
#' rafflesia_games |>
#'   dplyr::mutate(evaluate_positions(fen))
#'
#' @export
evaluate_positions <- function(fen) {
  ask_each(
    tibble::tibble(fen = as_vector(fen, "fen")), "evaluate",
    as_row = \(found) tibble::tibble(cp_static = as.integer(found$cp)),
    missing = tibble::tibble(cp_static = NA_integer_)
  )
}

#' Play moves on chess positions
#'
#' Gives the position that results from each position and the moves played
#' since. The moves are made as written, even when the rules do not allow
#' them, so a game can be followed through a mistake in its record or on the
#' board.
#'
#' @inheritParams analyse_positions
#' @param moves The moves to play on each position, written as in
#'   [analyse_positions()].
#'
#' @return A character vector with one position in Forsyth-Edwards Notation
#'   for each position or sequence of moves. Missing values give `NA`, and
#'   positions or moves that cannot be read, or moves from an empty square,
#'   do the same with one warning that names the rows.
#'
#' @examples
#' start <- "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
#' position_after(start, c("e2e4", "e2e4 e7e5", "e2e4 e7e5 e1e3"))
#'
#' @export
position_after <- function(fen, moves) {
  ask_each(
    with_moves(fen, moves), "after",
    as_row = \(found) tibble::tibble(after = found$fen),
    missing = tibble::tibble(after = NA_character_)
  )$after
}

#' White's expected score
#'
#' Turns evaluations into the share of the points that White can expect from
#' each position, from 0 when Black wins to 1 when White wins. Mates and
#' large advantages fit on this scale, and a pawn more counts for more in an
#' even position than in one that is already won.
#'
#' @details
#' The score is `1 / (1 + exp(-0.00368208 * cp))`, and 1 or 0 when a side
#' mates. Lichess fitted the constant in 2022 on 75,000 positions from rated
#' rapid games at 2300 or more
#' (<https://github.com/lichess-org/lila/pull/11148>). It was not fitted on
#' evaluations by 'Rafflesia', so the score is an approximation. The
#' evaluation graph of the engine's page uses the same score.
#'
#' @param cp Evaluations in hundredths of a pawn, positive when White is
#'   better, such as `cp` from [analyse_positions()] or `cp_static` from
#'   [evaluate_positions()].
#' @param mate The number of moves to mate, as `mate` from
#'   [analyse_positions()]. Where it is not missing, it is used instead of
#'   `cp`.
#' @param fen The positions in Forsyth-Edwards Notation. They are needed only
#'   where `mate` is 0, which means that the side to move is checkmated.
#'
#' @return A numeric vector from 0 to 1, with `NA` where the evaluation is
#'   missing.
#'
#' @seealso [geom_eval()] and [scale_y_eval()] to draw it.
#'
#' @examples
#' expected_score(c(-200, 0, 35, 200))
#'
#' analyse_positions("R5k1/5ppp/8/8/8/8/8/4K3 b - - 1 1") |>
#'   dplyr::mutate(score = expected_score(cp, mate, fen))
#'
#' @export
expected_score <- function(cp, mate = NULL, fen = NULL) {
  cp <- as_vector(cp, "cp", "numeric")
  mate <- as_vector(mate %||% NA, "mate", "numeric")
  if (is.null(fen) && any(mate == 0, na.rm = TRUE)) {
    rlang::abort("`fen` is needed where `mate` is 0, which means that the side to move is checkmated.")
  }
  given <- vctrs::vec_recycle_common(cp = cp, mate = mate, fen = as_vector(fen %||% NA, "fen"))
  won <- dplyr::case_when(
    given$mate > 0 ~ 1,
    given$mate < 0 ~ 0,
    given$mate == 0 ~ as.numeric(side_to_move(given$fen) == "Black")
  )
  # https://github.com/lichess-org/lila/pull/11148
  dplyr::coalesce(won, 1 / (1 + exp(-0.00368208 * given$cp)))
}

with_moves <- function(fen, moves, call = rlang::caller_env()) {
  fen <- as_vector(fen, "fen", call = call)
  moves <- as_moves(moves, call)
  if (length(fen) != length(moves) && length(fen) != 1 && length(moves) != 1) {
    rlang::abort(c(
      "`moves` must have one element for each position.",
      x = paste0("There are ", length(fen), " positions and ", length(moves), " sequences of moves."),
      i = "Write the moves of one position in one string, such as \"e2e4 e7e5\"."
    ), call = call)
  }
  tibble::tibble(fen = fen, moves = moves)
}

ask_each <- function(positions, order, ..., as_row, missing) {
  distinct <- vctrs::vec_unique(positions)
  each <- vctrs::vec_match(positions, distinct)
  found <- purrr::pmap(
    unname(as.list(distinct)),
    \(...) if (!anyNA(c(...))) ask_engine(order, ...),
    ...,
    .progress = "Going through positions"
  )
  warn_unread(purrr::map_chr(found, \(x) x$error %||% NA)[each])
  rows <- found |>
    purrr::map(\(x) if (is.null(x) || !is.null(x$error)) missing else as_row(x)) |>
    purrr::list_rbind(ptype = missing[0, ])
  dplyr::bind_cols(positions["fen"], vctrs::vec_slice(rows, each))
}

warn_unread <- function(errors, shown = 5) {
  unread <- which(!is.na(errors))
  if (length(unread) == 0) {
    return(invisible())
  }
  rows <- utils::head(unread, shown)
  rlang::warn(c(
    paste0(length(unread), " of ", length(errors), " positions could not be read and are `NA` in the result."),
    rlang::set_names(paste0("Row ", rows, ": ", stringr::str_trunc(errors[rows], 120)), "x"),
    if (length(unread) > shown) c(i = paste0("The other rows are ", toString(unread[-seq_len(shown)], width = 200), "."))
  ))
}
