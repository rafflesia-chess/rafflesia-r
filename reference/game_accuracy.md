# Accuracy of games

Gives the accuracy of each side over a game, from 0 to 100, as Lichess
computes it from the evaluations of the positions.

## Usage

``` r
game_accuracy(fen, cp, mate)
```

## Arguments

- fen:

  The positions of one game in Forsyth-Edwards Notation, in the order of
  play, including the final position.

- cp, mate:

  The evaluation of each position, as `cp` and `mate` from
  [`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md).

## Value

A tibble with one row and the columns `accuracy_white` and
`accuracy_black`, `NA` for a side without judged moves.

## Details

Each move gets an accuracy from the win percent that it lost for the
side that played it, as `accuracy` in
[`judge_moves()`](https://rafflesia-chess.github.io/rafflesia-r/reference/judge_moves.md).
The accuracy of a side is the mean of two means of its moves: a mean
weighted by how much the win percent varies around each move, so that
moves in sharp positions count for more, and the harmonic mean, which
weighs poor moves heavily. This is the method of Lichess
(<https://github.com/lichess-org/lila>, file
`modules/analyse/src/main/AccuracyPercent.scala`).

The win percent is 100 times
[`expected_score()`](https://rafflesia-chess.github.io/rafflesia-r/reference/expected_score.md),
with evaluations limited to 10 pawns either way and mates counted as 10
pawns, as on Lichess. The first position counts as 0.15 pawns where its
evaluation is missing, as in games from
[`read_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/read_pgn.md);
Lichess always counts it so. With the evaluations of Lichess, `cp_pgn`
and `mate_pgn`, the accuracy is the one Lichess shows. Other moves
without an evaluation before and after them, or near a missing
evaluation, are left out.

## See also

[`judge_moves()`](https://rafflesia-chess.github.io/rafflesia-r/reference/judge_moves.md)
for the accuracy of each move.

## Examples

``` r
rafflesia_games |>
  dplyr::filter(game <= 2) |>
  dplyr::mutate(analyse_positions(fen, depth = 4)) |>
  dplyr::summarise(game_accuracy(fen, cp, mate), .by = game)
#> # A tibble: 2 × 3
#>    game accuracy_white accuracy_black
#>   <int>          <dbl>          <dbl>
#> 1     1           95.1           98.4
#> 2     2           98.3           95.6
```
