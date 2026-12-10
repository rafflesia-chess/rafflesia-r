# Changelog

## rafflesia (development version)

- Release 0.5.2 of the engine, which can list the legal moves of a
  position and knows attacks on more valuable or unguarded pieces.
  `rafflesia_games` was played again with it and has 3,106 positions.
- A position that occurs several times, with the same moves, is searched
  once, so games that share an opening take less time.
- [`plot_position()`](https://rafflesia-chess.github.io/rafflesia-r/reference/plot_position.md)
  draws the board of the engine’s page
  (<https://rafflesia-chess.github.io>): its colours, pieces at 82% of
  the square, coordinates inside the squares at the edge, and arrows
  with an outline. With `score`, it adds an evaluation bar beside the
  board, with the score written below.
- [`expected_score()`](https://rafflesia-chess.github.io/rafflesia-r/reference/expected_score.md)
  turns evaluations and mates into White’s expected score, from 0 when
  Black wins to 1 when White wins.
- [`geom_eval()`](https://rafflesia-chess.github.io/rafflesia-r/reference/geom_eval.md)
  draws the evaluation over a game as the engine’s page does, and
  [`scale_y_eval()`](https://rafflesia-chess.github.io/rafflesia-r/reference/scale_y_eval.md)
  labels its axis in pawns.
  [`scale_fill_side()`](https://rafflesia-chess.github.io/rafflesia-r/reference/scale_colour_side.md)
  and
  [`scale_colour_side()`](https://rafflesia-chess.github.io/rafflesia-r/reference/scale_colour_side.md)
  colour White, Black and results like the pieces, and
  [`theme_rafflesia()`](https://rafflesia-chess.github.io/rafflesia-r/reference/theme_rafflesia.md)
  puts plots on the green of the board and draws layers without colours
  of their own in the light colour of the pieces. Plots need ggplot2
  4.0.0 or later.
- [`position_after()`](https://rafflesia-chess.github.io/rafflesia-r/reference/position_after.md)
  plays moves on positions as written, also moves that the rules do not
  allow, and gives the positions that result.

## rafflesia 0.1.0

First version, with release 0.2.0 of the engine.

- [`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md)
  gives the best move, the evaluation and the expected line of play for
  a column of positions.
- [`evaluate_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/evaluate_positions.md)
  evaluates positions without search.
- [`plot_position()`](https://rafflesia-chess.github.io/rafflesia-r/reference/plot_position.md)
  draws a position with ggplot2, with arrows for moves.
- `rafflesia_games` has the 2,823 positions of 24 games that the engine
  played against itself.
- [`engine_version()`](https://rafflesia-chess.github.io/rafflesia-r/reference/engine_version.md)
  gives the release of the engine.
