# rafflesia

rafflesia reads, analyses and draws chess games in R. Games become a
tibble with one row per position, which dplyr and ggplot2 take as it is.
Moves can be written in either notation, openings get their names, and
the chess engine
[Rafflesia](https://github.com/rafflesia-chess/rafflesia) analyses the
positions. The engine is part of the package and runs inside R through
[V8](https://cran.r-project.org/package=V8), so no chess program has to
be installed and nothing is sent over the internet. An engine such as
Stockfish can take its place.

## Installation

``` r

install.packages("pak")
pak::pak("rafflesia-chess/rafflesia-r")
```

## Read games

Lichess, Chess.com and most chess programs export games in [Portable
Game Notation](https://en.wikipedia.org/wiki/Portable_Game_Notation)
(PGN).
[`read_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/read_pgn.md)
reads a file of games. The package has one with the 24 games of
`rafflesia_games`, which the engine played against itself:

``` r

library(rafflesia)
library(dplyr)

games <- read_pgn(system.file("extdata", "rafflesia_games.pgn", package = "rafflesia"))
games |>
  select(game, white, black, ply, fen, played, san)
#> # A tibble: 2,725 x 7
#>    game white                    black                      ply fen                     played san  
#>   <int> <chr>                    <chr>                    <int> <chr>                   <chr>  <chr>
#> 1     1 Rafflesia 0.6.0, depth 3 Rafflesia 0.6.0, depth 6     0 rnbqkbnr/pppppppp/8/8/~ e2e4   e4   
#> 2     1 Rafflesia 0.6.0, depth 3 Rafflesia 0.6.0, depth 6     1 rnbqkbnr/pppppppp/8/8/~ e7e5   e5   
#> 3     1 Rafflesia 0.6.0, depth 3 Rafflesia 0.6.0, depth 6     2 rnbqkbnr/pppp1ppp/8/4p~ g1f3   Nf3  
#> 4     1 Rafflesia 0.6.0, depth 3 Rafflesia 0.6.0, depth 6     3 rnbqkbnr/pppp1ppp/8/4p~ b8c6   Nc6  
#> # i 2,721 more rows
```

Each game has a row for the position before each move and one for its
final position. `fen` is the position in [Forsyth-Edwards
Notation](https://en.wikipedia.org/wiki/Forsyth%E2%80%93Edwards_Notation)
(FEN), which most chess programs and websites can copy. `played` is the
move in the notation of the Universal Chess Interface (UCI), the square
it starts from and the square it goes to, as engines write moves. `san`
is the same move in standard algebraic notation (SAN), as books and
websites write them. The tags of the games, such as `white_elo`, are
columns too, and so are the marks of the moves such as `?!` in
`mark_pgn`, the comments, the clock times that Lichess and Chess.com
write, the time each move took in `spent`, the first variation of each
move in `line_pgn`, and the evaluations of games analysed on Lichess, in
`cp_pgn` and `mate_pgn`. Files can be compressed, or ZIP archives of PGN
files.
[`write_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/write_pgn.md)
writes such a table back to a file.

## Moves and positions

[`to_san()`](https://rafflesia-chess.github.io/rafflesia-r/reference/to_san.md)
and
[`to_uci()`](https://rafflesia-chess.github.io/rafflesia-r/reference/to_san.md)
write moves in either notation,
[`position_after()`](https://rafflesia-chess.github.io/rafflesia-r/reference/position_after.md)
gives the position after some moves, and
[`legal_moves()`](https://rafflesia-chess.github.io/rafflesia-r/reference/legal_moves.md)
lists the moves of a position.

``` r

start <- "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
to_uci(start, "e4 e5 Nf3 Nc6 Bb5")
#> [1] "e2e4 e7e5 g1f3 b8c6 f1b5"

after <- position_after(start, "e2e4 e7e5 g1f3 b8c6")
after
#> [1] "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3"
lengths(legal_moves(after))
#> [1] 27
```

[`position_after()`](https://rafflesia-chess.github.io/rafflesia-r/reference/position_after.md)
makes the moves as written, even when the rules do not allow them, so a
game recorded with a mistake can still be followed to its end. The other
functions play by the rules and name the moves that are not legal.

## Name openings

[`opening_of()`](https://rafflesia-chess.github.io/rafflesia-r/reference/opening_of.md)
names positions from `openings`, the 3,865 openings in [Lichess’s
table](https://github.com/lichess-org/chess-openings). A position is
found whichever order of moves reached it. Filled down within each game,
the names give the opening of every game:

``` r

library(tidyr)

games |>
  mutate(opening_of(fen)) |>
  fill(eco, opening, .by = game) |>
  slice_tail(n = 1, by = game) |>
  count(eco, opening, sort = TRUE)
#> # A tibble: 19 x 3
#>   eco   opening                                                              n
#>   <chr> <chr>                                                            <int>
#> 1 A22   English Opening: King's English Variation, Two Knights Variation     2
#> 2 A80   Dutch Defense                                                        2
#> 3 D37   Queen's Gambit Declined: Three Knights Variation                     2
#> 4 D45   Semi-Slav Defense: Main Line                                         2
#> # i 15 more rows
```

## Analyse positions

[`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md)
searches positions with the engine and returns the best move, the
evaluation and the expected line of play:

``` r

best <- analyse_positions(c(
  "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3",
  "6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1"
))
best
#> # A tibble: 2 x 7
#>   fen                                                            move     cp  mate depth nodes line 
#>   <chr>                                                          <chr> <int> <int> <int> <dbl> <lis>
#> 1 r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - ~ f1c4     25    NA    10 43169 <chr>
#> 2 6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1                              a1a8     NA     1     1    20 <chr>
```

`cp` is the evaluation in hundredths of a pawn and `mate` the number of
moves to mate. Both are positive when White is better. `line` holds the
best moves for both sides.

The search goes to a fixed depth, 10 half moves by default, and the
engine forgets everything between positions. The same position therefore
gives the same result on every computer. `ms` sets a time limit for each
position instead.

With `by_depth = TRUE`, the column `by_depth` has the result of each
depth, which shows how the engine’s choice changes as it looks further
ahead:

``` r

deep <- analyse_positions(best$fen[1], by_depth = TRUE)
deep$by_depth[[1]] |>
  select(depth, move, cp, nodes)
#> # A tibble: 10 x 4
#>    depth move     cp nodes
#>    <int> <chr> <int> <dbl>
#>  1     1 c2c3     11    37
#>  2     2 b1c3     24   205
#>  3     3 b1c3     18   328
#>  4     4 b1c3     18   518
#>  5     5 b1c3     18  1128
#>  6     6 b1c3     21  2026
#>  7     7 b1c3     11  2985
#>  8     8 b1c3     11  5215
#>  9     9 d2d4     20 13363
#> 10    10 f1c4     25 43169
```

A position that cannot be read gives a row of missing values, and one
warning names all such rows.

On a MacBook Pro with an M4 Pro, 100 positions from `rafflesia_games`
took on average

| Depth | Time per position |
|-------|-------------------|
| 6     | 4 ms              |
| 8     | 14 ms             |
| 10    | 50 ms             |
| 12    | 172 ms            |

## Add the results to a table

Inside [`mutate()`](https://dplyr.tidyverse.org/reference/mutate.html),
the results become columns of the table. In the games, one side looks 3
half moves ahead and the other 6:

``` r

games |>
  filter(game == 1) |>
  mutate(analyse_positions(fen, depth = 6), best = to_san(fen, move)) |>
  select(ply, san, best, cp, mate)
#> # A tibble: 117 x 5
#>     ply san   best     cp  mate
#>   <int> <chr> <chr> <int> <int>
#> 1     0 e4    e4       24    NA
#> 2     1 e5    e5       18    NA
#> 3     2 Nf3   Nf3      18    NA
#> 4     3 Nc6   Nc6      19    NA
#> # i 113 more rows
```

[`evaluate_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/evaluate_positions.md)
judges the pieces on the board without looking at any move. It takes
well under a millisecond for each position, but it is only meaningful
when nothing is about to be captured.

## Judge moves

[`judge_moves()`](https://rafflesia-chess.github.io/rafflesia-r/reference/judge_moves.md)
marks the moves that lose some of the expected score of the side that
played them: `?!` from 0.05, `?` from 0.10 and `??` from 0.15, the
limits of Lichess. The engine’s best move is not marked:

``` r

judged <- games |>
  filter(game == 3) |>
  mutate(analyse_positions(fen, depth = 6), judge_moves(fen, played, cp, mate, move))
judged |>
  filter(!is.na(mark)) |>
  select(ply, san, lost, mark, accuracy)
#> # A tibble: 3 x 5
#>     ply san     lost mark  accuracy
#>   <int> <chr>  <dbl> <chr>    <dbl>
#> 1    56 Re7   0.0666 ?!        75.0
#> 2    58 Qg3   0.255  ??        31.9
#> 3    62 Qd5   0.0771 ?!        74.8
```

`lost` is the share of the expected score that the move lost, and
`accuracy` the accuracy of the move as Lichess computes it, 100 for a
move that loses nothing.
[`plot_position()`](https://rafflesia-chess.github.io/rafflesia-r/reference/plot_position.md)
and
[`animate_game()`](https://rafflesia-chess.github.io/rafflesia-r/reference/animate_game.md)
draw the marks, and
[`write_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/write_pgn.md)
writes them with the evaluations and, after each marked move, the
engine’s line, as Lichess does:

``` r

judged |>
  mutate(cp_pgn = cp, mate_pgn = mate, mark_pgn = mark, line_pgn = if_else(is.na(mark), list(character()), line)) |>
  write_pgn("game_3.pgn")
```

    29. Re7 $6 { [%eval -1.74] } (29. c5 Ra1 30. Re1 Rxe1 31. Qxe1 Qd5 32. Qxa5) 29... Qd6+ { [%eval -1.6] }

[`game_accuracy()`](https://rafflesia-chess.github.io/rafflesia-r/reference/game_accuracy.md)
gives the accuracy of each side over a game, as Lichess shows it after a
game. Analysed 8 half moves deep, the side that looks 6 half moves ahead
in `rafflesia_games` plays more accurately than the side that looks 3:

``` r

rafflesia_games |>
  mutate(analyse_positions(fen, depth = 8)) |>
  summarise(game_accuracy(fen, cp, mate), .by = c(game, depth_white)) |>
  summarise(
    depth_3 = mean(if_else(depth_white == 3, accuracy_white, accuracy_black)),
    depth_6 = mean(if_else(depth_white == 6, accuracy_white, accuracy_black))
  )
#> # A tibble: 1 x 2
#>   depth_3 depth_6
#>     <dbl>   <dbl>
#> 1    90.4    95.3
```

## Another engine

Any engine that speaks the [UCI
protocol](https://backscattering.de/chess/uci/), such as
[Stockfish](https://stockfishchess.org), can analyse the positions in
place of Rafflesia, if it is installed on the computer and so is the
package [processx](https://cran.r-project.org/package=processx).
[`uci_engine()`](https://rafflesia-chess.github.io/rafflesia-r/reference/uci_engine.md)
takes the path to its program, or its name when it is on the search
path, and its options:

``` r

stockfish <- uci_engine("stockfish", options = list(Hash = 64))
analyse_positions(after, depth = 20, engine = stockfish)
#> # A tibble: 1 x 7
#>   fen                                                           move     cp  mate depth  nodes line 
#>   <chr>                                                         <chr> <int> <int> <int>  <dbl> <lis>
#> 1 r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq -~ f1b5     22    NA    20 996312 <chr>
```

Each engine evaluates on its own scale, so `cp` from two engines cannot
be compared directly.

## Draw a position

``` r

with(best[1, ], plot_position(fen, arrows = move, score = expected_score(cp, mate, fen)))
```

![A chess board after the moves e4 e5, Nf3 Nc6, with an arrow from f1 to
c4 and, to the right, an evaluation bar that is light up to just above
the middle and labelled 0.52](reference/figures/position.png)

The result is a ggplot object with alt text that lists the pieces.
Arrows can be written in either notation, and `white` and `black` write
the names of the players. `last` shades the squares of the move that led
to the position, and `mark` adds its mark in a rounded badge: teal, blue
and violet for good moves, yellow, orange and red for bad ones.
`theme = "purple"` draws the purple board of <https://mcanzi.de> in
place of the green one; the arrows take the other theme’s colour.
`score` adds the evaluation bar, light from White’s side up to White’s
expected score (see below). Drawing needs ggplot2 4.0.0 or later.

## Animate a game

[`animate_game()`](https://rafflesia-chess.github.io/rafflesia-r/reference/animate_game.md)
writes a game as a GIF, with the pieces sliding from square to square,
the last move shaded, the marks of the moves, the evaluation bar
following the game and the names of the players. It needs the gifski
package. The package has game 6 of the 2026 World Championship, which
Javokhir Sindarov won with Black against Gukesh D, without its
annotations:

``` r

game <- read_pgn(system.file("extdata", "gukesh_sindarov.pgn", package = "rafflesia"))
game |>
  mutate(analyse_positions(fen, depth = 10), judge_moves(fen, played, cp, mate, move)) |>
  animate_game(
    "game.gif", score = expected_score(cp, mate, fen), mark = mark,
    white = paste0(white, " (", white_elo, ")"), black = paste0(black, " (", black_elo, ")")
  )
```

![Game 6 of the 2026 World Championship, Gukesh D (2710) with White
against Sindarov, Javokhir (2782), with the pieces sliding from square
to square, the squares of each move shaded and the evaluation bar beside
the board moving with them. Rafflesia marks 17... Qd7 and 18. Nc5 with
?! in a yellow badge, 23. Qg4 with ?? in a red one and 25. Bxc4 with ?
in an orange one. Black takes back with 25... Qxc4, and White
resigns.](reference/figures/game.gif)

Each half move lasts a second by default, of which the piece slides for
0.4 seconds at 25 frames per second. A frame takes about 0.05 seconds to
draw, so the 66 half moves of this game take less than a minute.

## Draw games

[`expected_score()`](https://rafflesia-chess.github.io/rafflesia-r/reference/expected_score.md)
turns `cp` and `mate` into White’s expected score, from 0 when Black
wins to 1 when White wins, so that mates and large advantages fit on one
axis.
[`geom_eval()`](https://rafflesia-chess.github.io/rafflesia-r/reference/geom_eval.md)
draws it over a game like the graph on the engine’s page, and
[`scale_y_eval()`](https://rafflesia-chess.github.io/rafflesia-r/reference/scale_y_eval.md)
labels the axis in pawns. With a free x axis in each facet and no space
added to it, each graph fills its panel.
[`theme_rafflesia()`](https://rafflesia-chess.github.io/rafflesia-r/reference/theme_rafflesia.md)
puts a plot on the green of the board, or with `theme = "purple"` on the
purple.

``` r

library(ggplot2)

rafflesia_games |>
  filter(game <= 4) |>
  mutate(analyse_positions(fen, depth = 6)) |>
  ggplot(aes(ply, expected_score(cp, mate, fen))) +
  geom_eval() +
  scale_x_continuous(expand = expansion()) +
  scale_y_eval() +
  facet_wrap(vars(game), scales = "free_x") +
  labs(x = "Half move") +
  theme_minimal()
```

![Evaluation graphs of the first four games, light below the evaluation
and dark above it. Black wins games 1, 2 and 3 and White wins game 4. In
game 2 the side that searches 3 half moves ahead wins, in the others the
side that searches 6.](reference/figures/games.png)

[`scale_fill_side()`](https://rafflesia-chess.github.io/rafflesia-r/reference/scale_colour_side.md)
and
[`scale_colour_side()`](https://rafflesia-chess.github.io/rafflesia-r/reference/scale_colour_side.md)
give `"White"` and `"1-0"` the light colour of the pieces, `"Black"` and
`"0-1"` the dark one, and a draw, `"1/2-1/2"`, grey.

## The engine

[`engine_version()`](https://rafflesia-chess.github.io/rafflesia-r/reference/engine_version.md)
gives the release of Rafflesia inside the package, or the name and
version of another engine. Evaluations can change from one release to
the next, so report the version with your analysis. Its strength is
described in the [README of the
engine](https://github.com/rafflesia-chess/rafflesia#strength). It was
measured at one second a move, so it does not apply to a fixed depth.

## Development

The scripts in `data-raw` make the parts that are not written by hand.
`engine.R` copies a release of the engine, `shade.R` draws the shade of
each part in `pieces.svg` as a rim on the side away from the light,
`pieces.R` turns the drawings into polygons with rims, both reading them
with `paths.R`, `rafflesia_games.R` plays the games and writes them in
PGN, `openings.R` adds moves and positions to Lichess’s table of
openings, and `figure.R` draws the figures above, the graphs of the
games from the code shown with them. After a new release of the engine,
change its number in `engine.R` and run `engine.R`, `rafflesia_games.R`
and `figure.R`; after a change to a drawing, run `shade.R`, `pieces.R`
and `figure.R`.

MIT licence, see
[`LICENSE.md`](https://github.com/rafflesia-chess/rafflesia-r/blob/main/LICENSE.md).
The engine and the pieces were made for this project and have the same
licence. Lichess has placed its table of openings in the public domain
(CC0).

## AI usage disclosure

Generative AI was used in the development of this repository.

### Models and tools

- Claude Opus 5.5 (Anthropic), in Claude Code 2.1 and in Posit Assistant
  1.16 for RStudio 2026.11.0
- GLM 5.3 Flash (Z.ai), in Posit Assistant 1.16 for RStudio 2026.11.0

### Scope

Both models were used to refactor, debug and review the code, to write
tests and to draft the documentation. Some of this work was carried out
in agentic mode: the models edited files and ran code under the author’s
direction.

### Human oversight

The author made all primary architectural and design decisions, reviewed
and validated all AI-generated content before including it, and modified
it where necessary. The author takes full responsibility for the
accuracy, licensing and compliance of all content in this repository.
