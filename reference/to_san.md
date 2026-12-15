# Write moves in another notation

`to_san()` writes moves in standard algebraic notation (SAN), such as
`"Nf3"`, as in books and on most chess websites. `to_uci()` writes them
in the notation of the Universal Chess Interface (UCI), such as
`"g1f3"`, which the other functions of the package and chess engines
use. Each takes moves in either notation.

## Usage

``` r
to_san(fen, moves)

to_uci(fen, moves)
```

## Arguments

- fen:

  A character vector of positions in Forsyth-Edwards Notation. The last
  two fields, which count moves, can be left out.

- moves:

  The moves played from each position, written as in
  [`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md):
  strings such as `"e4 e5"` or a list of character vectors such as
  `line` from
  [`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md).

## Value

The moves in the same form as `moves`: a character vector with one
string for each position, or a list of character vectors. Missing values
give `NA`, and positions that cannot be read or moves that are not legal
do the same with one warning that names the rows.

## Details

The moves are played by the rules from each position, so each move must
be legal. Moves in SAN can have check signs and annotations, such as
`"Nf3+"` or `"e4!?"`, more letters than needed to tell moves apart, such
as `"Ngf3"`, and castling written with zeros, `"0-0"`.

## Examples

``` r
start <- "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
to_san(start, "e2e4 e7e5 g1f3 b8c6 f1b5")
#> [1] "e4 e5 Nf3 Nc6 Bb5"
to_uci(start, c("e4 e5 Nf3", "d4 d5 c4"))
#> [1] "e2e4 e7e5 g1f3" "d2d4 d7d5 c2c4"

best <- analyse_positions(start, depth = 6)
to_san(best$fen, best$line)
#> [[1]]
#> [1] "e4"  "e5"  "Nf3" "Nc6" "Nc3" "Nf6"
#> 
```
