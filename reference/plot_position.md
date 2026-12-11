# Draw a chess position

Draws the board and the pieces with ggplot2, with arrows for moves, the
last move and its mark, an evaluation bar and the names of the players
if wanted. Drawing needs ggplot2 4.0.0 or later.

## Usage

``` r
plot_position(
  fen,
  arrows = NULL,
  flip = FALSE,
  score = NULL,
  white = NULL,
  black = NULL,
  last = NULL,
  mark = NULL,
  theme = "green"
)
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

- white, black:

  The names of the players, written below and above the board from
  White's side, such as `"Gukesh D (2710)"`. `NULL`, the default, writes
  no name.

- last:

  The move that led to the position, in UCI notation, such as `"e2e4"`,
  whose two squares are shaded. `NULL`, the default, shades none.

- mark:

  The mark of `last`: `"!!"`, `"!"`, `"!?"`, `"?!"`, `"?"` or `"??"`,
  drawn in a rounded badge on the corner of the square the piece moved
  to, as from
  [`judge_moves()`](https://rafflesia-chess.github.io/rafflesia-r/reference/judge_moves.md)
  or `mark_pgn` from
  [`read_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/read_pgn.md).
  The good marks are teal, blue and violet, the bad ones yellow, orange
  and red, in both themes. `NULL` or `NA` draws no mark.

- theme:

  The colours of the board: `"green"` or `"purple"`, those of
  <https://mcanzi.de>. The arrows take the other theme's colour; the
  last move and the marks look the same in both.

## Value

A ggplot object, which can be changed with `+`.

## Details

The plot has alt text for screen readers that lists the pieces, the side
to move, the last move, the arrows and the expected score of the bar. It
can be changed with
[`ggplot2::labs()`](https://ggplot2.tidyverse.org/reference/labs.html).
The pieces were drawn for this package, and the board has the colours
and proportions of the one on the engine's page,
<https://rafflesia-chess.github.io>, and of <https://mcanzi.de>.

## Examples

``` r
fen <- "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3"
plot_position(fen)


best <- analyse_positions(fen, depth = 6)
plot_position(fen, arrows = best$move, score = expected_score(best$cp, best$mate, fen))


plot_position(fen, last = "b8c6", mark = "!", white = "Gukesh D", black = "Sindarov, Javokhir")
```
