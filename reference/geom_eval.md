# Draw the evaluation over a game

Fills the area below White's expected score in White's colour and the
area above it in Black's, with a line where the position is even, like
the evaluation graph of the engine's page.

## Usage

``` r
geom_eval(mapping = NULL, data = NULL, ...)
```

## Arguments

- mapping, data:

  The aesthetics and the data, as in other ggplot2 layers.

- ...:

  Other arguments of the layer, such as `na.rm` or `alpha`.

## Value

A ggplot2 layer.

## Details

`y` must be White's expected score from
[`expected_score()`](https://rafflesia-chess.github.io/rafflesia-r/reference/expected_score.md),
and `x` the half move or the move. Each game needs a plot, a facet or a
`group` of its own.
[`scale_y_eval()`](https://rafflesia-chess.github.io/rafflesia-r/reference/scale_y_eval.md)
labels the axis in pawns.

## See also

[`theme_rafflesia()`](https://rafflesia-chess.github.io/rafflesia-r/reference/theme_rafflesia.md)
for the colours of the board around the plot.

## Examples

``` r
library(ggplot2)

rafflesia_games |>
  dplyr::filter(game <= 4) |>
  dplyr::mutate(analyse_positions(fen, depth = 4)) |>
  ggplot(aes(ply, expected_score(cp, mate, fen))) +
  geom_eval() +
  scale_y_eval() +
  facet_wrap(vars(game)) +
  theme_rafflesia()
```
