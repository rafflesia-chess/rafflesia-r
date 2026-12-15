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
#' Another engine is started once for each call and gets the same positions
#' and moves, after 'Rafflesia' has checked them. Its evaluations are on its
#' own scale, so `cp` of two engines cannot be compared directly. Its results
#' are the same on every computer only at a fixed depth and with one thread,
#' the default of most engines.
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
#'   `"e2e4 e7e5"` or `"e4 e5"`, or a list of character vectors, such as
#'   `list(c("e2e4", "e7e5"))`. Moves can be written in UCI notation or in
#'   standard algebraic notation (SAN). One position can be combined with
#'   several sequences of moves.
#' @param engine `NULL` for 'Rafflesia', or another engine from
#'   [uci_engine()], such as 'Stockfish'. A path to the engine's program is
#'   also accepted.
#' @param by_depth If `TRUE`, the result has the column `by_depth` with the
#'   result of each depth the search completed.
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
#'   \item{by_depth}{With `by_depth = TRUE`, a list of tibbles with the
#'     columns `move`, `cp`, `mate`, `depth`, `nodes` and `line` and one row for
#'     each depth, from 1 to the depth reached. `nodes` counts the positions
#'     searched up to that depth. A position without legal moves has no rows,
#'     and a position that cannot be read has `NULL`. `tidyr::unnest()` turns
#'     them into one row per position and depth, which shows at which depth
#'     the engine finds a move.}
#' }
#'
#' @seealso [evaluate_positions()] for an evaluation without search,
#'   [to_san()] to write `line` in standard algebraic notation and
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
#' deeper <- analyse_positions(rafflesia_games$fen[20], depth = 6, by_depth = TRUE)
#' deeper$by_depth[[1]]
#'
#' @export
analyse_positions <- function(fen, depth = if (is.null(ms)) 10 else 60, ms = NULL, moves = NULL, engine = NULL,
                              by_depth = FALSE) {
  check_number(ms, Inf, optional = TRUE)
  check_number(depth, 60, whole = TRUE)
  check_bool(by_depth)
  positions <- with_moves(fen, moves %||% "")
  ask <- ask_engine
  if (!is.null(engine)) {
    session <- start_uci(engine)
    on.exit(session$stop())
    ask <- session$ask
  }
  unread <- tibble::tibble(
    move = NA_character_, cp = NA_integer_, mate = NA_integer_, depth = NA_integer_, nodes = NA_real_,
    line = list(NA_character_)
  )
  ask_each(
    positions, "analyse", depth, if (is.null(ms) || is.infinite(ms)) 0 else ms,
    ask = ask,
    as_row = \(found) {
      row <- search_rows(found)
      if (by_depth) tibble::tibble(row, by_depth = list(search_rows(found$depths))) else row
    },
    missing = if (by_depth) tibble::tibble(unread, by_depth = list(NULL)) else unread
  )
}

search_rows <- function(found) {
  line <- purrr::map(found$line %||% character(), split_moves)
  steps <- length(found$depth)
  tibble::tibble(
    move = purrr::map_chr(line, \(moves) moves[1]),
    cp = as.integer(unlist(found$cp) %||% rep(NA, steps)),
    mate = as.integer(unlist(found$mate) %||% rep(NA, steps)),
    depth = as.integer(unlist(found$depth)),
    nodes = as.numeric(unlist(found$nodes)),
    line = line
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
    positions_of(fen), "evaluate",
    as_row = \(found) tibble::tibble(cp_static = as.integer(found$cp)),
    missing = tibble::tibble(cp_static = NA_integer_)
  )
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
