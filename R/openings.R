#' Names of openings
#'
#' Gives the code in the Encyclopaedia of Chess Openings (ECO) and the name
#' of each position that has one in [openings].
#'
#' @details
#' A position is found by its pieces, the side to move and the castling
#' rights, so it is named whichever order of moves reached it. Positions
#' after the opening, and positions that no named line reaches, are `NA`. To
#' name the opening of each game, fill the names down within the game, so
#' that each position gets the last name reached before it (see the
#' examples). This is how Lichess names the openings of games.
#'
#' One position has two names in [openings], and gets the first.
#'
#' @inheritParams analyse_positions
#'
#' @return A tibble with one row per position, in the order of `fen`:
#' \describe{
#'   \item{eco}{The code of the opening, from `"A00"` to `"E99"`.}
#'   \item{opening}{The name of the opening, such as
#'     `"Sicilian Defense: Najdorf Variation"`.}
#' }
#'
#' @examples
#' opening_of(position_after(
#'   "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
#'   c("e2e4 c7c5", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6")
#' ))
#'
#' if (requireNamespace("tidyr", quietly = TRUE)) {
#'   rafflesia_games |>
#'     dplyr::mutate(opening_of(fen), .by = game, .keep = "none") |>
#'     tidyr::fill(eco, opening, .by = game) |>
#'     dplyr::slice_tail(n = 1, by = game)
#' }
#'
#' @export
opening_of <- function(fen) {
  found <- match(position_key(as_vector(fen, "fen")), position_key(rafflesia::openings$fen))
  tibble::tibble(eco = rafflesia::openings$eco[found], opening = rafflesia::openings$opening[found])
}
