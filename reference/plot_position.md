# Draw a chess position

Draws the board and the pieces with ggplot2, with arrows for moves and
an evaluation bar if wanted. Drawing needs ggplot2 4.0.0 or later.

## Usage

``` r
plot_position(fen, arrows = NULL, flip = FALSE, score = NULL)
```

## Arguments

- fen:

  One position in Forsyth-Edwards Notation.

- arrows:

  A character vector of moves to draw as arrows. Moves in UCI notation,
  such as `"e2e4"`, are not checked against the rules, so they can show
  plans or threats of either side. Moves in standard algebraic notation,
  such as `"e4"`, must be legal in the position. Missing values are left
  out.

- flip:

  If `TRUE`, the board is seen from Black's side.

- score:

  White's expected score from
  [`expected_score()`](https://rafflesia-chess.github.io/rafflesia-r/reference/expected_score.md),
  drawn as a bar to the right of the board in the colours of the pieces,
  light from White's side up to the score and dark above it, with the
  score written below in the colour of the theme's text, which
  `theme(geom = element_geom(ink = ))` changes for dark backgrounds.
  `NULL`, the default, draws no bar.

## Value

A ggplot object, which can be changed with `+`.

## Details

The plot has alt text for screen readers that lists the pieces, the side
to move, the arrows and the expected score of the bar. It can be changed
with
[`ggplot2::labs()`](https://ggplot2.tidyverse.org/reference/labs.html).
The pieces were drawn for this package, and the board has the colours
and proportions of the one on the engine's page,
<https://rafflesia-chess.github.io>.

## Examples

``` r
fen <- "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3"
plot_position(fen)


best <- analyse_positions(fen, depth = 6)
plot_position(fen, arrows = best$move, score = expected_score(best$cp, best$mate, fen))
```
