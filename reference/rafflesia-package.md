# rafflesia: Read, Analyse and Draw Chess Games

Tools for chess games and positions in tidy tables. Games in Portable
Game Notation ('PGN') are read and written with one row per position,
moves are converted between standard algebraic notation and the notation
of the Universal Chess Interface ('UCI'), legal moves are listed, and
openings are named from the table of chess openings by 'Lichess'.
Positions are analysed by 'Rafflesia', a chess engine with a neural
network written in 'JavaScript'
<https://github.com/rafflesia-chess/rafflesia> that is part of the
package and runs inside R through 'V8', so no chess program has to be
installed. Any engine that speaks 'UCI', such as 'Stockfish', can be
used instead. The search goes to a fixed depth by default, so the same
positions give the same results on every computer. Moves are marked as
inaccuracies, mistakes and blunders by the limits of 'Lichess', and each
side gets its accuracy over a game as 'Lichess' computes it. Positions
and the evaluation over games are drawn with 'ggplot2', and games are
animated as 'GIF' files with 'gifski'.

## Details

[`read_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/read_pgn.md)
reads games into a table with one row per position, and
[`write_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/write_pgn.md)
writes them.
[`to_san()`](https://rafflesia-chess.github.io/rafflesia-r/reference/to_san.md)
and
[`to_uci()`](https://rafflesia-chess.github.io/rafflesia-r/reference/to_san.md)
write moves in either notation,
[`legal_moves()`](https://rafflesia-chess.github.io/rafflesia-r/reference/legal_moves.md)
lists the moves of a position,
[`position_after()`](https://rafflesia-chess.github.io/rafflesia-r/reference/position_after.md)
plays moves, and
[`opening_of()`](https://rafflesia-chess.github.io/rafflesia-r/reference/opening_of.md)
names openings from
[openings](https://rafflesia-chess.github.io/rafflesia-r/reference/openings.md).

[`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md)
searches positions for the best move, with 'Rafflesia' or another engine
from
[`uci_engine()`](https://rafflesia-chess.github.io/rafflesia-r/reference/uci_engine.md),
and
[`evaluate_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/evaluate_positions.md)
judges them without search.
[`expected_score()`](https://rafflesia-chess.github.io/rafflesia-r/reference/expected_score.md)
turns evaluations into White's expected score,
[`judge_moves()`](https://rafflesia-chess.github.io/rafflesia-r/reference/judge_moves.md)
marks the moves that lose some of it, and
[`game_accuracy()`](https://rafflesia-chess.github.io/rafflesia-r/reference/game_accuracy.md)
gives the accuracy of each side as Lichess does.
[`plot_position()`](https://rafflesia-chess.github.io/rafflesia-r/reference/plot_position.md)
draws a position,
[`animate_game()`](https://rafflesia-chess.github.io/rafflesia-r/reference/animate_game.md)
writes a game as a GIF, and
[`geom_eval()`](https://rafflesia-chess.github.io/rafflesia-r/reference/geom_eval.md),
[`scale_y_eval()`](https://rafflesia-chess.github.io/rafflesia-r/reference/scale_y_eval.md),
[`scale_colour_side()`](https://rafflesia-chess.github.io/rafflesia-r/reference/scale_colour_side.md)
and
[`theme_rafflesia()`](https://rafflesia-chess.github.io/rafflesia-r/reference/theme_rafflesia.md)
draw games with ggplot2.
[rafflesia_games](https://rafflesia-chess.github.io/rafflesia-r/reference/rafflesia_games.md)
has games to try them on, and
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
