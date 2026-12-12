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
#' `modules/tree/src/main/Advice.scala`). Lichess marks moves that allow or
#' lose a forced mate by rules of its own, so its marks can differ there.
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
#'   \item{accuracy}{The accuracy of the move from 0 to 100, as Lichess
#'     computes it from the win percent the move lost: 100 when it lost
#'     nothing, about 65 for 10 percent and about 26 for 30 percent. See
#'     [game_accuracy()] for the win percent and the accuracy of a game.}
#' }
#'
#' @seealso [game_accuracy()] for the accuracy of each side over a game,
#'   [plot_position()] and [animate_game()] to draw the marks, and
#'   [write_pgn()] to write them.
#'
#' @examples
#' rafflesia_games |>
#'   dplyr::filter(game == 1, ply <= 30) |>
#'   dplyr::mutate(analyse_positions(fen, depth = 4)) |>
#'   dplyr::mutate(judge_moves(fen, played, cp, mate, move)) |>
#'   dplyr::filter(!is.na(mark)) |>
#'   dplyr::select(ply, san, lost, mark, accuracy)
#'
#' @export
judge_moves <- function(fen, played, cp, mate, best = NULL) {
  played <- as_vector(played, "played")
  if (dplyr::n_distinct(lengths(list(fen, played, best %||% fen))) > 1) {
    rlang::abort(paste(in_words(c("fen", "played", "best")), "must have one value for each position."))
  }
  score <- expected_score(cp, mate, fen)
  moves <- with_moves(fen, played)
  replayed <- play_moves(moves)
  uci <- purrr::map_chr(replayed$uci, \(moves) moves[1])
  follows <- position_key(purrr::map_chr(replayed$fens, \(fens) fens[2])) == position_key(dplyr::lead(moves$fen))
  lost_by <- \(scale) dplyr::if_else(follows, mover_loss(scale, moves$fen), NA)
  lost <- lost_by(score)
  judged <- dplyr::filter(move_marks, !is.na(least))
  mark <- c(NA, judged$mark)[findInterval(lost, judged$least) + 1]
  if (!is.null(best)) {
    mark[uci == as_vector(best, "best") & !is.na(uci)] <- NA
  }
  tibble::tibble(lost = lost, mark = mark, accuracy = move_accuracy(lost_by(win_percent(cp, mate, moves$fen))))
}

#' Accuracy of games
#'
#' Gives the accuracy of each side over a game, from 0 to 100, as Lichess
#' computes it from the evaluations of the positions.
#'
#' @details
#' Each move gets an accuracy from the win percent that it lost for the side
#' that played it, as `accuracy` in [judge_moves()]. The accuracy of a side is
#' the mean of two means of its moves: a mean weighted by how much the win
#' percent varies around each move, so that moves in sharp positions count
#' for more, and the harmonic mean, which weighs poor moves heavily. This is
#' the method of Lichess (<https://github.com/lichess-org/lila>, file
#' `modules/analyse/src/main/AccuracyPercent.scala`).
#'
#' The win percent is 100 times [expected_score()], with evaluations limited
#' to 10 pawns either way and mates counted as 10 pawns, as on Lichess. The
#' first position counts as 0.15 pawns where its evaluation is missing, as in
#' games from [read_pgn()]; Lichess always counts it so. With the evaluations
#' of Lichess, `cp_pgn` and `mate_pgn`, the accuracy is the one Lichess shows.
#' Other moves without an evaluation before and after them, or near a missing
#' evaluation, are left out.
#'
#' @param fen The positions of one game in Forsyth-Edwards Notation, in the
#'   order of play, including the final position.
#' @param cp,mate The evaluation of each position, as `cp` and `mate` from
#'   [analyse_positions()].
#'
#' @return A tibble with one row and the columns `accuracy_white` and
#'   `accuracy_black`, `NA` for a side without judged moves.
#'
#' @seealso [judge_moves()] for the accuracy of each move.
#'
#' @examples
#' rafflesia_games |>
#'   dplyr::filter(game <= 2) |>
#'   dplyr::mutate(analyse_positions(fen, depth = 4)) |>
#'   dplyr::summarise(game_accuracy(fen, cp, mate), .by = game)
#'
#' @export
game_accuracy <- function(fen, cp, mate) {
  fen <- as_vector(fen, "fen")
  win <- win_percent(cp, mate, fen)
  win <- dplyr::if_else(seq_along(win) == 1 & is.na(win), win_percent(15, NA, NA), win)
  size <- min(max((length(win) - 1) %/% 10, 2), 8)
  pairs <- seq_len(max(length(win) - 1, 0))
  ends <- pmin(pmax(pairs + 1, size), length(win))
  weights <- purrr::map2_dbl(pmax(ends - size + 1, 1), ends, \(from, to) {
    window <- win[from:to]
    min(max(sqrt(mean((window - mean(window))^2)), 0.5), 12)
  })
  mover <- side_to_move(fen[pairs])
  accuracy <- move_accuracy(mover_loss(win, fen)[pairs])
  side_accuracy <- \(side) {
    use <- mover %in% side & !is.na(accuracy) & !is.na(weights)
    if (!any(use)) {
      return(NA_real_)
    }
    weighted <- sum(accuracy[use] * weights[use]) / sum(weights[use])
    harmonic <- sum(use) / sum(1 / pmax(1, accuracy[use]))
    (weighted + harmonic) / 2
  }
  tibble::tibble(accuracy_white = side_accuracy("White"), accuracy_black = side_accuracy("Black"))
}

mover_loss <- function(values, fen) {
  (values - dplyr::lead(values)) * towards_white(side_to_move(fen))
}

win_percent <- function(cp, mate, fen, call = rlang::caller_env()) {
  given <- vctrs::vec_recycle_common(cp = as_vector(cp, "cp", "numeric", call), mate = mate, fen = fen, .call = call)
  mated <- expected_score(NA, given$mate, given$fen)
  100 * expected_score(pmin(pmax(dplyr::coalesce(2000 * mated - 1000, given$cp), -1000), 1000))
}

move_accuracy <- function(lost) {
  # https://github.com/lichess-org/lila/blob/master/modules/analyse/src/main/AccuracyPercent.scala
  found <- 103.1668100711649 * exp(-0.04354415386753951 * lost) - 3.166924740191411 + 1
  dplyr::if_else(lost <= 0, 100, pmin(pmax(found, 0), 100))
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
