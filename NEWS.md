# rafflesia 0.2.0

* The package is now a set of tools for chess games, with the title "Read, Analyse and Draw Chess Games".
* `read_pgn()` reads games in PGN into a tibble with one row per position, with the tags, the marks of the moves, comments, clock times, the time each move took, the first variation of each move and the evaluations of games analysed on Lichess. Files can be compressed or in ZIP archives. `write_pgn()` writes such a table to a file, and with it an analysis: evaluations, marks and the engine's lines.
* `to_san()` and `to_uci()` write moves in standard algebraic notation and in UCI notation, and `legal_moves()` lists the legal moves of positions.
* `opening_of()` names openings from `openings`, Lichess's table of 3,865 openings with their ECO codes.
* `uci_engine()` describes another engine that speaks the UCI protocol, such as Stockfish, which `analyse_positions(engine = )` uses in place of Rafflesia and `engine_version()` names. Running it needs processx.
* `analyse_positions()` takes moves in standard algebraic notation too, and names the half move of an illegal move. With `by_depth = TRUE` it adds the result of each depth of the search. `plot_position()` draws arrows for moves in standard algebraic notation too.
* `rafflesia_games` has the moves in standard algebraic notation in `san`, and the package has the games in PGN in `extdata/rafflesia_games.pgn`. `extdata/gukesh_sindarov.pgn` has game 6 of the 2026 World Championship, from a Lichess study without its annotations.
* Release 0.7.0 of the engine (`js/rafflesia.js`), which evaluates positions with a neural network that learned from positions Stockfish evaluated for Lichess, and is 228 Elo stronger than 0.5.2 at 0.4 seconds a move. `rafflesia_games` was played again with 0.6.0, which searches exactly as 0.7.0, and has 2,725 positions.
* A position that occurs several times, with the same moves, is searched once, so games that share an opening take less time.
* `plot_position()` draws the board of the engine's page (<https://rafflesia-chess.github.io>) and of <https://mcanzi.de>: green or purple squares (`theme`), pieces at 82% of the square, coordinates inside the squares at the edge, and translucent arrows in the other theme's colour. With `score`, it adds an evaluation bar beside the board in the colours of the pieces, with the score written below in the colour of the theme's text, and `white` and `black` write the names of the players above and below the board. `last` shades the squares of the last move, and `mark` draws its mark in a rounded badge on the square the piece moved to, in the same colours in both themes.
* `animate_game()` writes a game as an animated GIF on the board of `plot_position()`, in either theme, with the pieces sliding from square to square, the last move shaded, the marks of the moves, the evaluation bar following the game and the names of the players. Writing it needs gifski.
* `expected_score()` turns evaluations and mates into White's expected score, from 0 when Black wins to 1 when White wins.
* `judge_moves()` marks moves as `?!`, `?` or `??` when they lose 0.05, 0.10 or 0.15 of the expected score of the side that played them, the limits of Lichess, and gives the accuracy of each move as Lichess computes it. `game_accuracy()` gives the accuracy of each side over a game.
* `geom_eval()` draws the evaluation over a game as the engine's page does, and `scale_y_eval()` labels its axis in pawns. `scale_fill_side()` and `scale_colour_side()` colour White, Black and results like the pieces, and `theme_rafflesia()` puts plots on the green or purple of the board and draws layers without colours of their own in the light colour of the pieces. Plots need ggplot2 4.0.0 or later.
* `position_after()` plays moves on positions as written, also moves that the rules do not allow, and gives the positions that result.
* New hex logo: a white chess knight in a forest with red rafflesia flowers.

# rafflesia 0.1.0

First version, with release 0.2.0 of the engine.

* `analyse_positions()` gives the best move, the evaluation and the expected line of play for a column of positions.
* `evaluate_positions()` evaluates positions without search.
* `plot_position()` draws a position with ggplot2, with arrows for moves.
* `rafflesia_games` has the 2,823 positions of 24 games that the engine played against itself.
* `engine_version()` gives the release of the engine.
