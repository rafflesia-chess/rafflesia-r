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
#> # A tibble: 3,106 × 10
#>     game opening   depth_white depth_black   ply fen         played san   result
#>    <int> <chr>           <int>       <int> <int> <chr>       <chr>  <chr> <fct> 
#>  1     1 Ruy Lopez           3           6     0 rnbqkbnr/p… e2e4   e4    0-1   
#>  2     1 Ruy Lopez           3           6     1 rnbqkbnr/p… e7e5   e5    0-1   
#>  3     1 Ruy Lopez           3           6     2 rnbqkbnr/p… g1f3   Nf3   0-1   
#>  4     1 Ruy Lopez           3           6     3 rnbqkbnr/p… b8c6   Nc6   0-1   
#>  5     1 Ruy Lopez           3           6     4 r1bqkbnr/p… f1b5   Bb5   0-1   
#>  6     1 Ruy Lopez           3           6     5 r1bqkbnr/p… g8f6   Nf6   0-1   
#>  7     1 Ruy Lopez           3           6     6 r1bqkb1r/p… d2d4   d4    0-1   
#>  8     1 Ruy Lopez           3           6     7 r1bqkb1r/p… e5d4   exd4  0-1   
#>  9     1 Ruy Lopez           3           6     8 r1bqkb1r/p… e1g1   O-O   0-1   
#> 10     1 Ruy Lopez           3           6     9 r1bqkb1r/p… a7a6   a6    0-1   
#> # ℹ 3,096 more rows
#> # ℹ 1 more variable: cp_static <int>
```
