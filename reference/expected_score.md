# White's expected score

Turns evaluations into the share of the points that White can expect
from each position, from 0 when Black wins to 1 when White wins. Mates
and large advantages fit on this scale, and a pawn more counts for more
in an even position than in one that is already won.

## Usage

``` r
expected_score(cp, mate = NULL, fen = NULL)
```

## Arguments

- cp:

  Evaluations in hundredths of a pawn, positive when White is better,
  such as `cp` from
  [`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md)
  or `cp_static` from
  [`evaluate_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/evaluate_positions.md).

- mate:

  The number of moves to mate, as `mate` from
  [`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md).
  Where it is not missing, it is used instead of `cp`.

- fen:

  The positions in Forsyth-Edwards Notation. They are needed only where
  `mate` is 0, which means that the side to move is checkmated.

## Value

A numeric vector from 0 to 1, with `NA` where the evaluation is missing.

## Details

The score is `1 / (1 + exp(-0.00368208 * cp))`, and 1 or 0 when a side
mates. Lichess fitted the constant in 2022 on 75,000 positions from
rated rapid games at 2300 or more
(<https://github.com/lichess-org/lila/pull/11148>). It was not fitted on
evaluations by 'Rafflesia', so the score is an approximation. The
evaluation graph of the engine's page uses the same score.

## See also

[`geom_eval()`](https://rafflesia-chess.github.io/rafflesia-r/reference/geom_eval.md)
and
[`scale_y_eval()`](https://rafflesia-chess.github.io/rafflesia-r/reference/scale_y_eval.md)
to draw it.

## Examples

``` r
expected_score(c(-200, 0, 35, 200))
#> [1] 0.3237884 0.5000000 0.5321737 0.6762116

analyse_positions("R5k1/5ppp/8/8/8/8/8/4K3 b - - 1 1") |>
  dplyr::mutate(score = expected_score(cp, mate, fen))
#> # A tibble: 1 × 8
#>   fen                               move     cp  mate depth nodes line   score
#>   <chr>                             <chr> <int> <int> <int> <dbl> <list> <dbl>
#> 1 R5k1/5ppp/8/8/8/8/8/4K3 b - - 1 1 NA       NA     0     0     0 <chr>      1
```
