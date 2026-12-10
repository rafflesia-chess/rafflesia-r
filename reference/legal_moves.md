# Legal moves

Lists the moves that the rules allow in each position.

## Usage

``` r
legal_moves(fen)
```

## Arguments

- fen:

  A character vector of positions in Forsyth-Edwards Notation. The last
  two fields, which count moves, can be left out.

## Value

A list with one character vector of moves in UCI notation for each
position, empty when the game is over. Inside
[`dplyr::mutate()`](https://dplyr.tidyverse.org/reference/mutate.html)
it becomes a list column, which
[`tidyr::unnest()`](https://tidyr.tidyverse.org/reference/unnest.html)
turns into one row per move. Missing positions give `NA`, and positions
that cannot be read do the same with one warning that names the rows.

## Examples

``` r
legal_moves("6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1")
#> [[1]]
#>  [1] "a1a2" "a1a3" "a1a4" "a1a5" "a1a6" "a1a7" "a1a8" "a1b1" "a1c1" "a1d1"
#> [11] "e1d2" "e1e2" "e1f2" "e1d1" "e1f1"
#> 

rafflesia_games |>
  dplyr::filter(game == 1) |>
  dplyr::mutate(choices = lengths(legal_moves(fen)))
#> # A tibble: 117 × 10
#>     game opening depth_white depth_black   ply fen   played san   result choices
#>    <int> <chr>         <int>       <int> <int> <chr> <chr>  <chr> <fct>    <int>
#>  1     1 Ruy Lo…           3           6     0 rnbq… e2e4   e4    0-1         20
#>  2     1 Ruy Lo…           3           6     1 rnbq… e7e5   e5    0-1         20
#>  3     1 Ruy Lo…           3           6     2 rnbq… g1f3   Nf3   0-1         29
#>  4     1 Ruy Lo…           3           6     3 rnbq… b8c6   Nc6   0-1         29
#>  5     1 Ruy Lo…           3           6     4 r1bq… f1b5   Bb5   0-1         27
#>  6     1 Ruy Lo…           3           6     5 r1bq… g8f6   Nf6   0-1         30
#>  7     1 Ruy Lo…           3           6     6 r1bq… d2d4   d4    0-1         32
#>  8     1 Ruy Lo…           3           6     7 r1bq… e5d4   exd4  0-1         29
#>  9     1 Ruy Lo…           3           6     8 r1bq… e1g1   O-O   0-1         42
#> 10     1 Ruy Lo…           3           6     9 r1bq… a7a6   a6    0-1         29
#> # ℹ 107 more rows
```
