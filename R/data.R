#' Games that Rafflesia played against itself
#'
#' The positions of 24 games between two settings of the engine, one that
#' looks 3 half moves ahead and one that looks 6 half moves ahead.
#'
#' @details
#' Each of 12 openings was played twice, so that both settings had White
#' once. The moves of the opening were given, and all later moves are the best
#' moves that 'Rafflesia' 0.4.0 found at the depth of the side to move. The
#' games are played by the engine alone, so they show how depth affects its
#' play and say nothing about how people play.
#'
#' A game ends with checkmate, stalemate, the third repetition of a position,
#' fifty moves by each side without a capture or a pawn move, or a king alone
#' against a king with at most one bishop or knight.
#'
#' @format A tibble with 2,817 rows and 8 columns. Each row is a position, and
#'   the last row of a game is its final position.
#' \describe{
#'   \item{game}{The number of the game, from 1 to 24.}
#'   \item{opening}{The name of the opening.}
#'   \item{depth_white}{The depth of the search for White, 3 or 6 half moves.}
#'   \item{depth_black}{The depth of the search for Black, 3 or 6 half moves.}
#'   \item{ply}{The number of half moves played before the position, starting
#'     at 0.}
#'   \item{fen}{The position in Forsyth-Edwards Notation.}
#'   \item{played}{The move played in the position, such as `"e2e4"`, or `NA`
#'     in the final position.}
#'   \item{result}{The result of the game, a factor with the levels `"1-0"`
#'     (White won), `"1/2-1/2"` (a draw) and `"0-1"` (Black won).}
#' }
#'
#' @source Made by the script `data-raw/rafflesia_games.R` on
#'   <https://github.com/rafflesia-chess/rafflesia-r>.
#'
#' @examples
#' rafflesia_games |>
#'   dplyr::distinct(game, depth_white, depth_black, result) |>
#'   dplyr::count(depth_white, depth_black, result)
"rafflesia_games"
