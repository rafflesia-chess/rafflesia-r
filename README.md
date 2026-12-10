# rafflesia <img src="man/figures/logo.png" align="right" height="139" alt="rafflesia logo, a red flower with five spotted petals and a white chess knight in its cup" />

<!-- badges: start -->
[![R-CMD-check](https://github.com/rafflesia-chess/rafflesia-r/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/rafflesia-chess/rafflesia-r/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

rafflesia evaluates <span class="hl">a column of chess positions</span> and returns a tibble with the best move, the evaluation and the expected line of play. The chess engine, [Rafflesia](https://github.com/rafflesia-chess/rafflesia), is part of the package and runs inside R through [V8](https://cran.r-project.org/package=V8), so no chess program has to be installed and nothing is sent over the internet.

## Installation

```r
install.packages("pak")
pak::pak("rafflesia-chess/rafflesia-r")
```

## Analyse positions

Positions are given in [Forsyth-Edwards Notation](https://en.wikipedia.org/wiki/Forsyth%E2%80%93Edwards_Notation) (FEN), which most chess programs and websites can copy.

```r
library(rafflesia)

best <- analyse_positions(c(
  "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3",
  "6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1"
))
best
#> # A tibble: 2 x 7
#>   fen                                                       move     cp  mate depth nodes line 
#>   <chr>                                                     <chr> <int> <int> <int> <dbl> <lis>
#> 1 r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQ~ d2d4     28    NA    10 27373 <chr>
#> 2 6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1                         a1a8     NA     1     1    21 <chr>
```

`cp` is the evaluation in hundredths of a pawn and `mate` the number of moves to mate. Both are <span class="hl">positive when White is better</span>. `line` holds the best moves for both sides.

The search goes to a <span class="hl">fixed depth</span>, 10 half moves by default, and the engine forgets everything between positions. The same position therefore gives the same result on every computer. `ms` sets a time limit for each position instead.

A position that cannot be read gives a row of missing values, and one warning names all such rows.

On a MacBook Pro with an M4 Pro, 100 positions from `rafflesia_games` took on average

| Depth | Time per position |
|---|---|
| 6 | 3 ms |
| 8 | 13 ms |
| 10 | 81 ms |
| 12 | 279 ms |

## Add the results to a table

`rafflesia_games` has the 3,106 positions of 24 games that the engine played against itself, with one side looking 3 half moves ahead and the other 6. Inside `mutate()`, the results become columns of the table:

```r
library(dplyr)

rafflesia_games |>
  filter(game == 1) |>
  mutate(analyse_positions(fen, depth = 6)) |>
  select(ply, played, move, cp, mate)
#> # A tibble: 117 x 5
#>      ply played move     cp  mate
#>    <int> <chr>  <chr> <int> <int>
#>  1     0 e2e4   d2d4     12    NA
#>  2     1 e7e5   d7d5     18    NA
#>  3     2 g1f3   d2d4     13    NA
#>  4     3 b8c6   d7d5     21    NA
#> # i 113 more rows
```

`evaluate_positions()` judges the pieces on the board without looking at any move. It takes well under a millisecond for each position, but it is only meaningful when nothing is about to be captured.

`position_after()` gives the position after some moves. It makes them as written, even when the rules do not allow them, so a game recorded with a mistake can still be followed to its end.

## Draw a position

```r
with(best[1, ], plot_position(fen, arrows = move, score = expected_score(cp, mate, fen)))
```

<img src="man/figures/position.png" width="400" alt="A chess board after the moves e4 e5, Nf3 Nc6, with an arrow from d2 to d4 and, to the right, an evaluation bar that is light up to just above the middle and labelled 0.53" />

The result is a ggplot object with alt text that lists the pieces. `score` adds the evaluation bar, light from White's side up to White's expected score (see below). Drawing needs ggplot2 4.0.0 or later.

## Draw games

`expected_score()` turns `cp` and `mate` into <span class="hl">White's expected score</span>, from 0 when Black wins to 1 when White wins, so that mates and large advantages fit on one axis. `geom_eval()` draws it over a game like the graph on the engine's page, `scale_y_eval()` labels the axis in pawns, and `theme_rafflesia()` puts the plot on the green of the board.

```r
library(ggplot2)

rafflesia_games |>
  filter(game <= 4) |>
  mutate(analyse_positions(fen, depth = 6)) |>
  ggplot(aes(ply, expected_score(cp, mate, fen))) +
  geom_eval() +
  scale_y_eval() +
  facet_wrap(vars(game)) +
  labs(x = "Half move") +
  theme_rafflesia()
```

<img src="man/figures/games.png" width="700" alt="Evaluation graphs of the first four games, light below the evaluation and dark above it. Black wins games 1, 2 and 3 and White wins game 4. In game 2 the side that searches 3 half moves ahead wins, in the others the side that searches 6." />

`scale_fill_side()` and `scale_colour_side()` give `"White"` and `"1-0"` the light colour of the pieces, `"Black"` and `"0-1"` the dark one, and a draw, `"1/2-1/2"`, grey.

## The engine

`engine_version()` gives the release of Rafflesia inside the package. Evaluations can change from one release to the next, so report the version with your analysis. Its strength is described in the [README of the engine](https://github.com/rafflesia-chess/rafflesia#strength). It was measured at one second a move, so it does not apply to a fixed depth.

## Development

The scripts in `data-raw` make the parts that are not written by hand. `engine.R` copies a release of the engine, `pieces.R` turns the drawings in `pieces.svg` into polygons with rims, `rafflesia_games.R` plays the games and `figure.R` draws the figures above. After a new release of the engine, change its number in `engine.R` and run `engine.R`, `rafflesia_games.R` and `figure.R`.

MIT licence, see [LICENSE](https://github.com/rafflesia-chess/rafflesia-r/blob/main/LICENSE). The engine and the pieces were made for this project and have the same licence.
