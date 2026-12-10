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
  of the game. Columns `mark_pgn`, `comment`, `clock`, `cp_pgn` and
  `mate_pgn`, as from
  [`read_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/read_pgn.md),
  are written with the moves: the marks as the glyphs `$1` to `$6` of
  the PGN standard, the rest as comments. Marks from
  [`judge_moves()`](https://rafflesia-chess.github.io/rafflesia-r/reference/judge_moves.md)
  are written with `dplyr::mutate(mark_pgn = mark)`.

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
position is missing.

Columns with one value in each game become tags, named as in PGN:
`white_elo` becomes `WhiteElo` and `eco` becomes `ECO`. The seven tags
that every game must have come first, with `"?"` where they are missing,
and a missing `result` is written as `"*"`. Other columns that change
within a game are left out.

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
#> [12] "1. e4 e5 2. Nf3 Nc6 3. Bb5 Nf6 4. d4 exd4 5. O-O a6 6. Bc4 Nxe4 7. Bd5 Nf6 8."  
#> [13] "Re1+ Be7 9. Bb3 d5 10. Nxd4 O-O 11. Nxc6 bxc6 12. Nc3 Bd6 13. Qd3 Re8 14. Be3"  
#> [14] "Ng4 15. h3 Nxe3 16. Rxe3 Rxe3 17. Qxe3 Be6 18. Re1 Qh4 19. Qd3 Bc5 20. Qf3 Re8" 
#> [15] "21. Ba4 Bd7 22. Rxe8+ Bxe8 23. Qf5 g6 24. Qf3 a5 25. a3 Kg7 26. Bb3 Bd7 27. Ba4"
unlink(file)
```
