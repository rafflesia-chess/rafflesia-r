# rafflesia (development version)

- Release 0.5.1 of the engine, which can list the legal moves of a position. `rafflesia_games` was played again with it and has 2,817 positions.
- A position that occurs several times, with the same moves, is searched once, so games that share an opening take less time.
- `plot_position()` draws the board of the engine's page (rafflesia-chess.github.io): its colours, pieces at 82% of the square, coordinates inside the squares at the edge, and arrows with an outline.
- `position_after()` plays moves on positions as written, also moves that the rules do not allow, and gives the positions that result.

# rafflesia 0.1.0

First version, with release 0.2.0 of the engine.

- `analyse_positions()` gives the best move, the evaluation and the expected line of play for a column of positions.
- `evaluate_positions()` evaluates positions without search.
- `plot_position()` draws a position with ggplot2, with arrows for moves.
- `rafflesia_games` has the 2,823 positions of 24 games that the engine played against itself.
- `engine_version()` gives the release of the engine.
