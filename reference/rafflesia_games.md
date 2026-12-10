# Games that Rafflesia played against itself

The positions of 24 games between two settings of the engine, one that
looks 3 half moves ahead and one that looks 6 half moves ahead.

## Usage

``` r
rafflesia_games
```

## Format

A tibble with 3,106 rows and 9 columns. Each row is a position, and the
last row of a game is its final position.

- game:

  The number of the game, from 1 to 24.

- opening:

  The name of the opening.

- depth_white:

  The depth of the search for White, 3 or 6 half moves.

- depth_black:

  The depth of the search for Black, 3 or 6 half moves.

- ply:

  The number of half moves played before the position, starting at 0.

- fen:

  The position in Forsyth-Edwards Notation.

- played:

  The move played in the position, such as `"e2e4"`, or `NA` in the
  final position.

- san:

  The same move in standard algebraic notation, such as `"e4"`.

- result:

  The result of the game, a factor with the levels `"1-0"` (White won),
  `"1/2-1/2"` (a draw) and `"0-1"` (Black won).

## Source

Made by the script `data-raw/rafflesia_games.R` on
<https://github.com/rafflesia-chess/rafflesia-r>, which also writes the
games in PGN to the file `extdata/rafflesia_games.pgn` of the package.

## Details

Each of 12 openings was played twice, so that both settings had White
once. The moves of the opening were given, and all later moves are the
best moves that 'Rafflesia' 0.5.2 found at the depth of the side to
move. The games are played by the engine alone, so they show how depth
affects its play and say nothing about how people play.

A game ends with checkmate, stalemate, the third repetition of a
position, fifty moves by each side without a capture or a pawn move, or
a king alone against a king with at most one bishop or knight.

## Examples

``` r
rafflesia_games |>
  dplyr::distinct(game, depth_white, depth_black, result) |>
  dplyr::count(depth_white, depth_black, result)
#> # A tibble: 5 × 4
#>   depth_white depth_black result      n
#>         <int>       <int> <fct>   <int>
#> 1           3           6 1/2-1/2     2
#> 2           3           6 0-1        10
#> 3           6           3 1-0         8
#> 4           6           3 1/2-1/2     3
#> 5           6           3 0-1         1
```
