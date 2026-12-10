#' Play moves on chess positions
#'
#' Gives the position that results from each position and the moves played
#' since. The moves are made as written, even when the rules do not allow
#' them, so a game can be followed through a mistake in its record or on the
#' board.
#'
#' @inheritParams analyse_positions
#' @param moves The moves to play on each position in UCI notation, written
#'   as in [analyse_positions()]. [to_uci()] converts moves in standard
#'   algebraic notation.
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

#' Write moves in another notation
#'
#' `to_san()` writes moves in standard algebraic notation (SAN), such as
#' `"Nf3"`, as in books and on most chess websites. `to_uci()` writes them in
#' UCI notation, such as `"g1f3"`, which the other functions of the package
#' and chess engines use. Each takes moves in either notation.
#'
#' @details
#' The moves are played by the rules from each position, so each move must
#' be legal. Moves in SAN can have check signs and annotations, such as
#' `"Nf3+"` or `"e4!?"`, more letters than needed to tell moves apart, such
#' as `"Ngf3"`, and castling written with zeros, `"0-0"`.
#'
#' @inheritParams analyse_positions
#' @param moves The moves played from each position, written as in
#'   [analyse_positions()]: strings such as `"e4 e5"` or a list of character
#'   vectors such as `line` from [analyse_positions()].
#'
#' @return The moves in the same form as `moves`: a character vector with
#'   one string for each position, or a list of character vectors. Missing
#'   values give `NA`, and positions that cannot be read or moves that are not
#'   legal do the same with one warning that names the rows.
#'
#' @examples
#' start <- "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
#' to_san(start, "e2e4 e7e5 g1f3 b8c6 f1b5")
#' to_uci(start, c("e4 e5 Nf3", "d4 d5 c4"))
#'
#' best <- analyse_positions(start, depth = 6)
#' to_san(best$fen, best$line)
#'
#' @export
to_san <- function(fen, moves) {
  rewrite_moves(fen, moves, "san")
}

#' @rdname to_san
#' @export
to_uci <- function(fen, moves) {
  rewrite_moves(fen, moves, "uci")
}

rewrite_moves <- function(fen, moves, notation, call = rlang::caller_env()) {
  written <- ask_moves(with_moves(fen, moves, call), "line", notation)
  if (is.list(moves)) written else as_moves(written)
}

#' Legal moves
#'
#' Lists the moves that the rules allow in each position.
#'
#' @inheritParams analyse_positions
#'
#' @return A list with one character vector of moves in UCI notation for each
#'   position, empty when the game is over. Inside [dplyr::mutate()] it
#'   becomes a list column, which `tidyr::unnest()` turns into one row per
#'   move. Missing positions give `NA`, and positions that cannot be read do
#'   the same with one warning that names the rows.
#'
#' @examples
#' legal_moves("6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1")
#'
#' rafflesia_games |>
#'   dplyr::filter(game == 1) |>
#'   dplyr::mutate(choices = lengths(legal_moves(fen)))
#'
#' @export
legal_moves <- function(fen) {
  ask_moves(with_moves(fen), "legal", "moves")
}

ask_moves <- function(positions, order, field) {
  ask_each(
    positions, order,
    as_row = \(found) tibble::tibble(moves = listed(found[[field]])),
    missing = tibble::tibble(moves = list(NA_character_))
  )$moves
}
