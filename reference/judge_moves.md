# Judge moves

Marks the moves of games as `?!`, `?` or `??` by how much of the
expected score they lost, from evaluations such as those of
[`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md).

## Usage

``` r
judge_moves(fen, played, cp, mate, best = NULL)
```

## Arguments

- fen:

  The positions in Forsyth-Edwards Notation, in the order of play.

- played:

  The move played in each position, in UCI or standard algebraic
  notation, with `NA` at the end of a game.

- cp, mate:

  The evaluation of each position, as `cp` and `mate` from
  [`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md).

- best:

  The engine's best move in each position, as `move` from
  [`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md).
  `NULL`, the default, marks best moves too.

## Value

A tibble with one row per position:

- lost:

  The share of the expected score that the move lost for the side that
  played it, from -1 to 1. It is negative when the evaluation rose after
  the move, and `NA` when the move is missing or cannot be judged.

- mark:

  `"?!"`, `"?"` or `"??"`, or `NA`.

- accuracy:

  The accuracy of the move from 0 to 100, as Lichess computes it from
  the win percent the move lost: 100 when it lost nothing, about 65 for
  10 percent and about 26 for 30 percent. See
  [`game_accuracy()`](https://rafflesia-chess.github.io/rafflesia-r/reference/game_accuracy.md)
  for the win percent and the accuracy of a game.

## Details

Each row is a position and the move played in it, as in
[`read_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/read_pgn.md)
and
[rafflesia_games](https://rafflesia-chess.github.io/rafflesia-r/reference/rafflesia_games.md).
The move is judged by the expected score of the side that played it,
from
[`expected_score()`](https://rafflesia-chess.github.io/rafflesia-r/reference/expected_score.md),
before the move and in the next row, the position after it. A move that
loses 0.05 of the expected score is marked `?!`, 0.10 `?` and 0.15 `??`,
the limits of Lichess and of the engine's page. On Lichess's scale of
winning chances, from -1 to 1, these are 0.1, 0.2 and 0.3
(<https://github.com/lichess-org/lila>, file
`modules/tree/src/main/Advice.scala`). Lichess marks moves that allow or
lose a forced mate by rules of its own, so its marks can differ there.

The engine's best move, `best`, is not marked, because then a deeper
search and not the move changed the evaluation. A move whose next row is
not the position after it, such as the last move of a game cut short
before the next game, is not judged, so games need no grouping.

## See also

[`game_accuracy()`](https://rafflesia-chess.github.io/rafflesia-r/reference/game_accuracy.md)
for the accuracy of each side over a game,
[`plot_position()`](https://rafflesia-chess.github.io/rafflesia-r/reference/plot_position.md)
and
[`animate_game()`](https://rafflesia-chess.github.io/rafflesia-r/reference/animate_game.md)
to draw the marks, and
[`write_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/write_pgn.md)
to write them.

## Examples

``` r
rafflesia_games |>
  dplyr::filter(game == 1, ply <= 30) |>
  dplyr::mutate(analyse_positions(fen, depth = 4)) |>
  dplyr::mutate(judge_moves(fen, played, cp, mate, move)) |>
  dplyr::filter(!is.na(mark)) |>
  dplyr::select(ply, san, lost, mark, accuracy)
#> # A tibble: 0 × 5
#> # ℹ 5 variables: ply <int>, san <chr>, lost <dbl>, mark <chr>, accuracy <dbl>
```
