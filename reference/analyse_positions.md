# Analyse chess positions

Searches each position with 'Rafflesia' and returns the best move, the
evaluation and the line of play the engine expects.

## Usage

``` r
analyse_positions(
  fen,
  depth = if (is.null(ms)) 10 else 60,
  ms = NULL,
  moves = NULL,
  engine = NULL,
  by_depth = FALSE
)
```

## Arguments

- fen:

  A character vector of positions in Forsyth-Edwards Notation. The last
  two fields, which count moves, can be left out.

- depth:

  The depth of the search in half moves, from 1 to 60. The default is
  10, or 60 when `ms` is given.

- ms:

  The most time to think about each position, in milliseconds. `NULL`,
  the default, sets no limit.

- moves:

  The moves played since each position, so that the engine analyses the
  position after them and sees repetitions. Either a character vector
  with the moves of one position in each string, such as `"e2e4 e7e5"`
  or `"e4 e5"`, or a list of character vectors, such as
  `list(c("e2e4", "e7e5"))`. Moves can be written in UCI notation or in
  standard algebraic notation (SAN). One position can be combined with
  several sequences of moves.

- engine:

  `NULL` for 'Rafflesia', or another engine from
  [`uci_engine()`](https://rafflesia-chess.github.io/rafflesia-r/reference/uci_engine.md),
  such as 'Stockfish'. A path to the engine's program is also accepted.

- by_depth:

  If `TRUE`, the result has the column `by_depth` with the result of
  each depth the search completed.

## Value

A tibble with one row per position, in the order of `fen`:

- fen:

  The position as given.

- move:

  The best move, as the square it starts from and the square it goes to,
  such as `"e2e4"`. A promotion ends in the letter of the new piece,
  such as `"e7e8q"`, and castling is the move of the king.

- cp:

  The evaluation in hundredths of a pawn, positive when White is better.
  `NA` when a mate was found.

- mate:

  The number of moves to mate, positive when White mates and negative
  when Black mates. `NA` when no mate was found.

- depth:

  The depth reached, in half moves. It is lower than asked for when a
  mate was found or the time was over.

- nodes:

  The number of positions searched.

- line:

  A list of character vectors with the best moves for both sides, at
  most eight, starting with `move`.

- by_depth:

  With `by_depth = TRUE`, a list of tibbles with the columns `move`,
  `cp`, `mate`, `depth`, `nodes` and `line` and one row for each depth,
  from 1 to the depth reached. `nodes` counts the positions searched up
  to that depth. A position without legal moves has no rows, and a
  position that cannot be read has `NULL`.
  [`tidyr::unnest()`](https://tidyr.tidyverse.org/reference/unnest.html)
  turns them into one row per position and depth, which shows at which
  depth the engine finds a move.

## Details

With `depth` alone, the engine forgets everything between positions and
always searches equally far. A position then gets the same result on
every computer, wherever it stands in the data. With `ms`, the result
depends on the speed of the computer. The engine can stop before `ms` is
over when the best move is clear.

Each additional half move takes longer than the one before. Try a few
rows first to see how long your data will take.

A position without legal moves has `NA` as `move`, an empty `line` and a
`depth` of 0. Its `mate` is 0 when the side to move is checkmated, and
its `cp` is 0 when it is stalemate.

Missing positions give a row of missing values. Positions that cannot be
read, and positions with an illegal move in `moves`, do the same with
one warning that names the rows.

Another engine is started once for each call and gets the same positions
and moves, after 'Rafflesia' has checked them. Its evaluations are on
its own scale, so `cp` of two engines cannot be compared directly. Its
results are the same on every computer only at a fixed depth and with
one thread, the default of most engines.

## See also

[`evaluate_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/evaluate_positions.md)
for an evaluation without search,
[`to_san()`](https://rafflesia-chess.github.io/rafflesia-r/reference/to_san.md)
to write `line` in standard algebraic notation and
[`plot_position()`](https://rafflesia-chess.github.io/rafflesia-r/reference/plot_position.md)
to draw a position.

## Examples

``` r
analyse_positions(c(
  "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3",
  "6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1"
), depth = 6)
#> # A tibble: 2 × 7
#>   fen                                        move     cp  mate depth nodes line 
#>   <chr>                                      <chr> <int> <int> <int> <dbl> <lis>
#> 1 r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PP… b1c3     21    NA     6  2026 <chr>
#> 2 6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1          a1a8     NA     1     1    20 <chr>

rafflesia_games |>
  dplyr::filter(game == 1, ply <= 12) |>
  dplyr::mutate(analyse_positions(fen, depth = 4))
#> # A tibble: 13 × 15
#>     game opening   depth_white depth_black   ply fen   played san   result move 
#>    <int> <chr>           <int>       <int> <int> <chr> <chr>  <chr> <fct>  <chr>
#>  1     1 Ruy Lopez           3           6     0 rnbq… e2e4   e4    0-1    e2e4 
#>  2     1 Ruy Lopez           3           6     1 rnbq… e7e5   e5    0-1    e7e5 
#>  3     1 Ruy Lopez           3           6     2 rnbq… g1f3   Nf3   0-1    g1f3 
#>  4     1 Ruy Lopez           3           6     3 rnbq… b8c6   Nc6   0-1    b8c6 
#>  5     1 Ruy Lopez           3           6     4 r1bq… f1b5   Bb5   0-1    b1c3 
#>  6     1 Ruy Lopez           3           6     5 r1bq… g8f6   Nf6   0-1    g8f6 
#>  7     1 Ruy Lopez           3           6     6 r1bq… b1c3   Nc3   0-1    b1c3 
#>  8     1 Ruy Lopez           3           6     7 r1bq… f8d6   Bd6   0-1    f8c5 
#>  9     1 Ruy Lopez           3           6     8 r1bq… d2d4   d4    0-1    d2d4 
#> 10     1 Ruy Lopez           3           6     9 r1bq… e5d4   exd4  0-1    e5d4 
#> 11     1 Ruy Lopez           3           6    10 r1bq… f3d4   Nxd4  0-1    f3d4 
#> 12     1 Ruy Lopez           3           6    11 r1bq… a7a6   a6    0-1    a7a6 
#> 13     1 Ruy Lopez           3           6    12 r1bq… b5e2   Be2   0-1    b5e2 
#> # ℹ 5 more variables: cp <int>, mate <int>, depth <int>, nodes <dbl>,
#> #   line <list>

deeper <- analyse_positions(rafflesia_games$fen[20], depth = 6, by_depth = TRUE)
deeper$by_depth[[1]]
#> # A tibble: 6 × 6
#>   move     cp  mate depth nodes line     
#>   <chr> <int> <int> <int> <dbl> <list>   
#> 1 d7d6      1    NA     1    30 <chr [1]>
#> 2 f6e4     -9    NA     2   402 <chr [2]>
#> 3 f6e4    -16    NA     3   580 <chr [3]>
#> 4 f6e4    -48    NA     4   826 <chr [4]>
#> 5 f6e4    -50    NA     5  1107 <chr [5]>
#> 6 f6e4    -70    NA     6  2460 <chr [7]>
```
