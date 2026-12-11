#' Judge moves
#'
#' Marks the moves of games as `?!`, `?` or `??` by how much of the expected
#' score they lost, from evaluations such as those of [analyse_positions()].
#'
#' @details
#' Each row is a position and the move played in it, as in [read_pgn()] and
#' [rafflesia_games]. The move is judged by the expected score of the side
#' that played it, from [expected_score()], before the move and in the next
#' row, the position after it. A move that loses 0.05 of the expected score
#' is marked `?!`, 0.10 `?` and 0.15 `??`, the limits of Lichess and of the
#' engine's page. On Lichess's scale of winning chances, from -1 to 1, these
#' are 0.1, 0.2 and 0.3 (<https://github.com/lichess-org/lila>, file
#' `modules/tree/src/main/Advice.scala`).
#'
#' The engine's best move, `best`, is not marked, because then a deeper
#' search and not the move changed the evaluation. A move whose next row is
#' not the position after it, such as the last move of a game cut short
#' before the next game, is not judged, so games need no grouping.
#'
#' @param fen The positions in Forsyth-Edwards Notation, in the order of
#'   play.
#' @param played The move played in each position, in UCI or standard
#'   algebraic notation, with `NA` at the end of a game.
#' @param cp,mate The evaluation of each position, as `cp` and `mate` from
#'   [analyse_positions()].
#' @param best The engine's best move in each position, as `move` from
#'   [analyse_positions()]. `NULL`, the default, marks best moves too.
#'
#' @return A tibble with one row per position:
#' \describe{
#'   \item{lost}{The share of the expected score that the move lost for the
#'     side that played it, from -1 to 1. It is negative when the evaluation
#'     rose after the move, and `NA` when the move is missing or cannot be
#'     judged.}
#'   \item{mark}{`"?!"`, `"?"` or `"??"`, or `NA`.}
#' }
#'
#' @seealso [plot_position()] and [animate_game()] to draw the marks, and
#'   [write_pgn()] to write them.
#'
#' @examples
#' rafflesia_games |>
#'   dplyr::filter(game == 1, ply <= 30) |>
#'   dplyr::mutate(analyse_positions(fen, depth = 4)) |>
#'   dplyr::mutate(judge_moves(fen, played, cp, mate, move)) |>
#'   dplyr::filter(!is.na(mark)) |>
#'   dplyr::select(ply, san, lost, mark)
#'
#' @export
judge_moves <- function(fen, played, cp, mate, best = NULL) {
  played <- as_vector(played, "played")
  if (dplyr::n_distinct(lengths(list(fen, played, best %||% fen))) > 1) {
    rlang::abort(paste(in_words(c("fen", "played", "best")), "must have one value for each position."))
  }
  score <- expected_score(cp, mate, fen)
  moves <- with_moves(fen, played)
  replayed <- ask_each(
    moves, "line",
    as_row = \(found) tibble::tibble(uci = as.character(unlist(found$uci)), after = found$fens[[2]]),
    missing = tibble::tibble(uci = NA_character_, after = NA_character_)
  )
  follows <- position_key(replayed$after) == position_key(dplyr::lead(moves$fen))
  lost <- dplyr::if_else(follows, (score - dplyr::lead(score)) * towards_white(side_to_move(moves$fen)), NA)
  judged <- dplyr::filter(move_marks, !is.na(least))
  mark <- c(NA, judged$mark)[findInterval(lost, judged$least) + 1]
  if (!is.null(best)) {
    mark[replayed$uci == as_vector(best, "best") & !is.na(replayed$uci)] <- NA
  }
  tibble::tibble(lost = lost, mark = mark)
}

move_marks <- tibble::tibble(
  mark = c("!!", "!", "!?", "?!", "?", "??"),
  nag = c(3L, 1L, 5L, 6L, 2L, 4L),
  name = c("very good move", "good move", "speculative move", "questionable move", "poor move", "very poor move"),
  role = c("very-good", "good", "speculative", "inaccuracy", "mistake", "blunder"),
  least = c(NA, NA, NA, 0.05, 0.10, 0.15)
)

mark_field <- function(mark, field, by = "mark") {
  move_marks[[field]][match(mark, move_marks[[by]])]
}

read_marks <- function(values, positions, call = rlang::caller_env()) {
  as.character(read_per_position(
    values, positions, \(x) all(is.na(x) | x %in% move_marks$mark), "mark",
    paste0("one of ", in_words(move_marks$mark, "or"), ", or `NA`"),
    call = call
  ))
}
