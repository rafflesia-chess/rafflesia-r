# Write games in PGN

Writes games from a table with one row for each position, such as one
from
[`read_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/read_pgn.md)
or
[rafflesia_games](https://rafflesia-chess.github.io/rafflesia-r/reference/rafflesia_games.md),
to a file in Portable Game Notation (PGN), which chess websites and
programs can import.

## Usage

``` r
write_pgn(data, file)
```

## Arguments

- data:

  A data frame with one row for each position, in the order of play, and
  the columns `game`, `fen` and `played`, the move played in each
  position in UCI or standard algebraic notation, with `NA` at the end
  of the game. Columns `mark_pgn`, `comment`, `clock`, `cp_pgn`,
  `mate_pgn` and `line_pgn`, as from
  [`read_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/read_pgn.md),
  are written with the moves: the marks as the glyphs `$1` to `$6` of
  the PGN standard, the variations in brackets after the moves they
  replace, the rest as comments. After
  [`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md)
  and
  [`judge_moves()`](https://rafflesia-chess.github.io/rafflesia-r/reference/judge_moves.md),
  `dplyr::mutate(cp_pgn = cp, mate_pgn = mate, mark_pgn = mark)` writes
  the analysis, and
  `line_pgn = dplyr::if_else(is.na(mark), list(character()), line)` adds
  the engine's line after each marked move, as Lichess does.

- file:

  The path of the file to write.

## Value

`data`, invisibly.

## Details

The moves of each game are played by the rules from its first position
and written in standard algebraic notation, whichever notation `played`
has. A game whose first position is not the standard starting position
gets the tags `SetUp` and `FEN`. Games with a move that is not legal are
left out, with one warning that names them, and so are games whose first
position is missing. Variations with a move that is not legal are left
out in the same way.

Columns with one value in each game become tags, named as in PGN:
`white_elo` becomes `WhiteElo` and `eco` becomes `ECO`. The seven tags
that every game must have come first, with `"?"` where they are missing,
and a missing `result` is written as `"*"`. Dates are written as in PGN,
such as `"2026.11.27"`. Other columns that change within a game are left
out. The character `}`, which ends a comment in PGN, is left out of
comments. The file is in UTF-8.

## Examples

``` r
file <- tempfile(fileext = ".pgn")
rafflesia_games |>
  dplyr::filter(game <= 2) |>
  write_pgn(file)
readLines(file, n = 15)
#>  [1] "[Event \"?\"]"                                                                
#>  [2] "[Site \"?\"]"                                                                 
#>  [3] "[Date \"????.??.??\"]"                                                        
#>  [4] "[Round \"?\"]"                                                                
#>  [5] "[White \"?\"]"                                                                
#>  [6] "[Black \"?\"]"                                                                
#>  [7] "[Result \"0-1\"]"                                                             
#>  [8] "[Opening \"Ruy Lopez\"]"                                                      
#>  [9] "[DepthWhite \"3\"]"                                                           
#> [10] "[DepthBlack \"6\"]"                                                           
#> [11] ""                                                                             
#> [12] "1. e4 e5 2. Nf3 Nc6 3. Bb5 Nf6 4. Nc3 Bd6 5. d4 exd4 6. Nxd4 a6 7. Be2 O-O 8."
#> [13] "Nf5 Bb4 9. O-O Bxc3 10. bxc3 Nxe4 11. Nxg7 Kxg7 12. c4 Kg8 13. Bb2 d6 14. Bd3"
#> [14] "f5 15. f3 Nc5 16. Re1 Rf7 17. f4 Qf8 18. a4 Bd7 19. a5 Re8 20. Qd2 Rfe7 21."  
#> [15] "Rxe7 Qxe7 22. Rf1 Qe3+ 23. Qxe3 Rxe3 24. Rd1 Nxa5 25. Ra1 Nxd3 26. cxd3 Rxd3" 
unlink(file)
```
