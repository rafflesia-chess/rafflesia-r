# rafflesia: Analyse Chess Positions with the 'Rafflesia' Engine

Evaluates many chess positions at once with 'Rafflesia', a small chess
engine written in 'JavaScript'
<https://github.com/rafflesia-chess/rafflesia>. Positions are given in
Forsyth-Edwards Notation, for example as a column of a table, and the
best move, the evaluation and the expected line of play are returned as
a tibble with one row per position. The search goes to a fixed depth by
default, so the same positions give the same results on every computer.
The engine is part of the package and runs inside R through 'V8',
without a separate chess program or a connection to the internet.
Positions can be drawn with 'ggplot2', and so can the evaluation over a
game. A table of games that the engine played against itself is
included.

## Details

[`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md)
searches positions for the best move and
[`evaluate_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/evaluate_positions.md)
judges them without search.
[`expected_score()`](https://rafflesia-chess.github.io/rafflesia-r/reference/expected_score.md)
turns evaluations into White's expected score.
[`plot_position()`](https://rafflesia-chess.github.io/rafflesia-r/reference/plot_position.md)
draws a position, and
[`geom_eval()`](https://rafflesia-chess.github.io/rafflesia-r/reference/geom_eval.md),
[`scale_y_eval()`](https://rafflesia-chess.github.io/rafflesia-r/reference/scale_y_eval.md),
[`scale_colour_side()`](https://rafflesia-chess.github.io/rafflesia-r/reference/scale_colour_side.md)
and
[`theme_rafflesia()`](https://rafflesia-chess.github.io/rafflesia-r/reference/theme_rafflesia.md)
draw games with ggplot2.
[rafflesia_games](https://rafflesia-chess.github.io/rafflesia-r/reference/rafflesia_games.md)
has positions to try them on, and
[`engine_version()`](https://rafflesia-chess.github.io/rafflesia-r/reference/engine_version.md)
names the release of the engine.

The engine is started when it is first needed and runs on one processor
core. It is the file `js/rafflesia.js` of the package, an unchanged copy
of a release on <https://github.com/rafflesia-chess/rafflesia>.

## See also

Useful links:

- <https://github.com/rafflesia-chess/rafflesia-r>

- <https://rafflesia-chess.github.io/rafflesia-r/>

- Report bugs at <https://github.com/rafflesia-chess/rafflesia-r/issues>

## Author

**Maintainer**: Massimiliano Canzi <massimiliano.canzi@uni-konstanz.de>
([ORCID](https://orcid.org/0000-0001-6124-0321)) \[copyright holder\]

Authors:

- Massimiliano Canzi <massimiliano.canzi@uni-konstanz.de>
  ([ORCID](https://orcid.org/0000-0001-6124-0321)) \[copyright holder\]
