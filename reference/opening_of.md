# Names of openings

Gives the code in the Encyclopaedia of Chess Openings (ECO) and the name
of each position that has one in
[openings](https://rafflesia-chess.github.io/rafflesia-r/reference/openings.md).

## Usage

``` r
opening_of(fen)
```

## Arguments

- fen:

  A character vector of positions in Forsyth-Edwards Notation. The last
  two fields, which count moves, can be left out.

## Value

A tibble with one row per position, in the order of `fen`:

- eco:

  The code of the opening, from `"A00"` to `"E99"`.

- opening:

  The name of the opening, such as
  `"Sicilian Defense: Najdorf Variation"`.

## Details

A position is found by its pieces, the side to move and the castling
rights, so it is named whichever order of moves reached it. Positions
after the opening, and positions that no named line reaches, are `NA`.
To name the opening of each game, fill the names down within the game,
so that each position gets the last name reached before it (see the
examples). This is how Lichess names the openings of games.

One position has two names in
[openings](https://rafflesia-chess.github.io/rafflesia-r/reference/openings.md),
and gets the first.

## Examples

``` r
opening_of(position_after(
  "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
  c("e2e4 c7c5", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6")
))
#> # A tibble: 2 × 2
#>   eco   opening                            
#>   <chr> <chr>                              
#> 1 B20   Sicilian Defense                   
#> 2 B90   Sicilian Defense: Najdorf Variation

rafflesia_games |>
  dplyr::mutate(opening_of(fen), .by = game, .keep = "none") |>
  tidyr::fill(eco, opening, .by = game) |>
  dplyr::slice_tail(n = 1, by = game)
#> # A tibble: 24 × 3
#>     game opening                                                    eco  
#>    <int> <chr>                                                      <chr>
#>  1     1 Ruy Lopez: Berlin Defense, Nyholm Attack                   C65  
#>  2     2 Four Knights Game: Spanish Variation, Rubinstein Variation C48  
#>  3     3 Four Knights Game: Italian Variation                       C50  
#>  4     4 Italian Game: Classical Variation                          C53  
#>  5     5 Petrov's Defense: Modern Attack                            C43  
#>  6     6 Petrov's Defense: Modern Attack, Symmetrical Variation     C43  
#>  7     7 Sicilian Defense: Smith-Morra Gambit                       B21  
#>  8     8 Sicilian Defense: Closed                                   B23  
#>  9     9 French Defense: Hecht-Reefschläger Variation               C10  
#> 10    10 French Defense: Hecht-Reefschläger Variation               C10  
#> # ℹ 14 more rows
```
