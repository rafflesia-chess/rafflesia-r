# Evaluate chess positions without search

Gives the engine's judgement of the pieces on the board, without looking
at any move. It is much faster than
[`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md),
but it does not see that a piece can be taken or that mate is near, so
it is only meaningful for quiet positions.

## Usage

``` r
evaluate_positions(fen)
```

## Arguments

- fen:

  A character vector of positions in Forsyth-Edwards Notation. The last
  two fields, which count moves, can be left out.

## Value

A tibble with one row per position, in the order of `fen`:

- fen:

  The position as given.

- cp_static:

  The evaluation in hundredths of a pawn, positive when White is better,
  on the same scale as `cp` in
  [`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md).

Missing positions give `NA`, and positions that cannot be read do the
same with one warning that names the rows.

## Examples

``` r
evaluate_positions("rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1")
#> # A tibble: 1 × 2
#>   fen                                                        cp_static
#>   <chr>                                                          <int>
#> 1 rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1        39

rafflesia_games |>
  dplyr::mutate(evaluate_positions(fen))
#> # A tibble: 3,106 × 9
#>     game opening   depth_white depth_black   ply fen     played result cp_static
#>    <int> <chr>           <int>       <int> <int> <chr>   <chr>  <fct>      <int>
#>  1     1 Ruy Lopez           3           6     0 rnbqkb… e2e4   0-1           12
#>  2     1 Ruy Lopez           3           6     1 rnbqkb… e7e5   0-1           39
#>  3     1 Ruy Lopez           3           6     2 rnbqkb… g1f3   0-1           12
#>  4     1 Ruy Lopez           3           6     3 rnbqkb… b8c6   0-1           13
#>  5     1 Ruy Lopez           3           6     4 r1bqkb… f1b5   0-1            0
#>  6     1 Ruy Lopez           3           6     5 r1bqkb… g8f6   0-1           -3
#>  7     1 Ruy Lopez           3           6     6 r1bqkb… d2d4   0-1           -4
#>  8     1 Ruy Lopez           3           6     7 r1bqkb… e5d4   0-1           22
#>  9     1 Ruy Lopez           3           6     8 r1bqkb… e1g1   0-1          -27
#> 10     1 Ruy Lopez           3           6     9 r1bqkb… a7a6   0-1           -4
#> # ℹ 3,096 more rows
```
