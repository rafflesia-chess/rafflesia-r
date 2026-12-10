# Chess openings

The 3,865 named lines of Lichess's table of chess openings, with their
codes in the Encyclopaedia of Chess Openings (ECO).

## Usage

``` r
openings
```

## Format

A tibble with 3,865 rows and 5 columns:

- eco:

  The code of the opening, from `"A00"` to `"E99"`.

- opening:

  The name of the opening.

- san:

  The moves of the line in standard algebraic notation, such as
  `"e4 c5"`.

- uci:

  The same moves in UCI notation, such as `"e2e4 c7c5"`.

- fen:

  The position at the end of the line in Forsyth-Edwards Notation.

## Source

The table <https://github.com/lichess-org/chess-openings>, which Lichess
has placed in the public domain (CC0), as it stood on 20 November 2026.
The script `data-raw/openings.R` on
<https://github.com/rafflesia-chess/rafflesia-r> adds the moves in UCI
notation and the positions.

## Details

Each line is a well-known order of moves, or the most common one in
games of masters, that reaches the named position. Some openings have
more than one line, so that orders of moves that lead to the same
position get the same name. The names are in English, in the form
`"Opening: Variation, Subvariation"`.
[`opening_of()`](https://rafflesia-chess.github.io/rafflesia-r/reference/opening_of.md)
names positions from this table.

## Examples

``` r
openings |>
  dplyr::count(volume = substr(eco, 1, 1))
#> # A tibble: 5 × 2
#>   volume     n
#>   <chr>  <int>
#> 1 A        823
#> 2 B        781
#> 3 C       1250
#> 4 D        644
#> 5 E        367
```
