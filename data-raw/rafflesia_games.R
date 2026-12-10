devtools::load_all()
library(dplyr)
library(purrr)
library(stringr)
library(tibble)
library(tidyr)

openings <- tribble(
  ~opening, ~moves,
  "Ruy Lopez", "e2e4 e7e5 g1f3 b8c6 f1b5",
  "Italian Game", "e2e4 e7e5 g1f3 b8c6 f1c4",
  "Petrov Defence", "e2e4 e7e5 g1f3 g8f6",
  "Sicilian Defence", "e2e4 c7c5",
  "French Defence", "e2e4 e7e6",
  "Caro-Kann Defence", "e2e4 c7c6",
  "Queen's Gambit Declined", "d2d4 d7d5 c2c4 e7e6",
  "Slav Defence", "d2d4 d7d5 c2c4 c7c6",
  "King's Indian Defence", "d2d4 g8f6 c2c4 g7g6 b1c3 f8g7",
  "Nimzo-Indian Defence", "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4",
  "Dutch Defence", "d2d4 f7f5",
  "English Opening", "c2c4"
)

drawn <- function(fens) {
  position <- fen_field(fens, 1, 4)
  few <- str_remove_all(fen_field(last(fens), 1), "[^A-Za-z]") |> str_detect("^([Kk]{2}|[Kk]*[BbNn][Kk]*)$")
  few || as.integer(fen_field(last(fens), 5)) >= 100 || sum(position == last(position)) >= 3
}

play_game <- function(moves, depth_white, depth_black) {
  played <- str_split_1(moves, " ")
  fens <- accumulate(played, position_after, .init = start_fen)
  repeat {
    to_move <- side_to_move(last(fens))
    found <- analyse_positions(start_fen, if (to_move == "White") depth_white else depth_black, moves = str_flatten(played, " "))
    if (is.na(found$move) || drawn(fens)) break
    played <- c(played, found$move)
    fens <- c(fens, position_after(last(fens), found$move))
  }
  score <- if (is.na(found$move)) expected_score(found$cp, found$mate, last(fens)) else 0.5
  result <- results[3 - 2 * score]
  tibble(ply = seq_along(fens) - 1L, fen = fens, played = c(played, NA), result = result)
}

rafflesia_games <- openings |>
  expand_grid(tibble(depth_white = c(3L, 6L), depth_black = c(6L, 3L))) |>
  mutate(game = row_number(), positions = pmap(list(moves, depth_white, depth_black), play_game)) |>
  unnest(positions) |>
  mutate(san = to_san(fen, played), result = factor(result, levels = results)) |>
  select(game, opening, depth_white, depth_black, ply, fen, played, san, result)

usethis::use_data(rafflesia_games, overwrite = TRUE, compress = "xz", version = 3)

rafflesia_games |>
  mutate(
    event = "Rafflesia against itself",
    site = "rafflesia-r",
    round = as.character(game),
    white = str_glue("Rafflesia {engine_version()}, depth {depth_white}"),
    black = str_glue("Rafflesia {engine_version()}, depth {depth_black}")
  ) |>
  select(game, event, site, round, white, black, result, ply, fen, played) |>
  write_pgn("inst/extdata/rafflesia_games.pgn")
