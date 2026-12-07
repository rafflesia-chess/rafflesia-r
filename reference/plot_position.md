# Draw a chess position

Draws the board and the pieces with ggplot2, with arrows for moves if
wanted. Drawing needs the ggplot2 package.

## Usage

``` r
plot_position(fen, arrows = NULL, flip = FALSE)
```

## Arguments

- fen:

  One position in Forsyth-Edwards Notation.

- arrows:

  A character vector of moves to draw as arrows, such as `"e2e4"`. They
  are not checked against the rules. Missing values are left out.

- flip:

  If `TRUE`, the board is seen from Black's side.

## Value

A ggplot object, which can be changed with `+`.

## Details

The plot has alt text for screen readers that lists the pieces, the side
to move and the arrows. It can be changed with
[`ggplot2::labs()`](https://ggplot2.tidyverse.org/reference/labs.html).
The pieces were drawn for this package, and the board has the colours
and proportions of the one on the engine's page,
<https://rafflesia-chess.github.io>.

## Examples

``` r
fen <- "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3"
plot_position(fen)


best <- analyse_positions(fen, depth = 6)
plot_position(fen, arrows = best$move)
```
