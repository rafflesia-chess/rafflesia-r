# Play moves on chess positions

Gives the position that results from each position and the moves played
since. The moves are made as written, even when the rules do not allow
them, so a game can be followed through a mistake in its record or on
the board.

## Usage

``` r
position_after(fen, moves)
```

## Arguments

- fen:

  A character vector of positions in Forsyth-Edwards Notation. The last
  two fields, which count moves, can be left out.

- moves:

  The moves to play on each position in UCI notation, written as in
  [`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md).
  [`to_uci()`](https://rafflesia-chess.github.io/rafflesia-r/reference/to_san.md)
  converts moves in standard algebraic notation.

## Value

A character vector with one position in Forsyth-Edwards Notation for
each position or sequence of moves. Missing values give `NA`, and
positions or moves that cannot be read, or moves from an empty square,
do the same with one warning that names the rows.

## Examples

``` r
start <- "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
position_after(start, c("e2e4", "e2e4 e7e5", "e2e4 e7e5 e1e3"))
#> [1] "rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1"  
#> [2] "rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2"
#> [3] "rnbqkbnr/pppp1ppp/8/4p3/4P3/4K3/PPPP1PPP/RNBQ1BNR b kq - 1 2"
```
