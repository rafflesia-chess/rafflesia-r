# Animate a game

Writes a game as an animated GIF on the board of
[`plot_position()`](https://rafflesia-chess.github.io/rafflesia-r/reference/plot_position.md),
with the pieces sliding from square to square, the squares of the last
move shaded and, if wanted, the marks of the moves, the evaluation bar
following the game and the names of the players. Animating needs ggplot2
4.0.0 or later and gifski.

## Usage

``` r
animate_game(
  data,
  file,
  score = NULL,
  mark = NULL,
  white = NULL,
  black = NULL,
  flip = FALSE,
  seconds = 1,
  fps = 25,
  size = 480,
  theme = "green",
  background = "white"
)
```

## Arguments

- data:

  A data frame with the positions of one game, in the columns `fen` and
  `played`, as from
  [`read_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/read_pgn.md).

- file:

  The path of the GIF file to write.

- score:

  White's expected score in each position, from 0 to 1, drawn as the bar
  of
  [`plot_position()`](https://rafflesia-chess.github.io/rafflesia-r/reference/plot_position.md).
  It is evaluated in `data`, so it can be
  `expected_score(cp, mate, fen)` after
  [`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md).
  `NULL`, the default, draws no bar.

- mark:

  The mark of the move played in each position, such as `mark` from
  [`judge_moves()`](https://rafflesia-chess.github.io/rafflesia-r/reference/judge_moves.md)
  or `mark_pgn` from
  [`read_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/read_pgn.md),
  drawn as in
  [`plot_position()`](https://rafflesia-chess.github.io/rafflesia-r/reference/plot_position.md).
  It is evaluated in `data`. `NULL`, the default, draws no mark.

- white, black:

  The names of the players, written below and above the board from
  White's side. They are evaluated in `data`, so they can be `white` and
  `black` from
  [`read_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/read_pgn.md),
  or `paste0(white, " (", white_elo, ")")` with the ratings. `NULL`, the
  default, writes no name.

- flip:

  If `TRUE`, the board is seen from Black's side.

- seconds:

  The time of each half move in seconds.

- fps:

  Frames per second: 10, 20, 25 or 50. More frames make the pieces slide
  more smoothly and take longer to draw.

- size:

  The width and height of the animation in pixels.

- theme:

  The colours of the board: `"green"` or `"purple"`, as in
  [`plot_position()`](https://rafflesia-chess.github.io/rafflesia-r/reference/plot_position.md).

- background:

  The colour around the board, such as `"white"` or `"#0b110e"`. On a
  dark colour the score is written in the light colour of the pieces.

## Value

`data`, invisibly, so that the call can end a pipe.

## Details

The rows of `data` are the positions of one game in the order of play,
such as one game from
[`read_pgn()`](https://rafflesia-chess.github.io/rafflesia-r/reference/read_pgn.md)
or
[rafflesia_games](https://rafflesia-chess.github.io/rafflesia-r/reference/rafflesia_games.md).
The move in `played` leads from each position to the next, so the
animation ends with the last row: the first 20 half moves of a game are
the rows with `ply` up to 20. Captured pieces stay until the capturing
piece has arrived, castling moves the rook with the king, and a pawn
turns into its new piece when it reaches the last rank. The mark of a
move appears when the piece has arrived.

Each half move lasts `seconds`: the piece slides for 0.4 seconds, or
half of `seconds` if that is shorter, and the position then stands
still. The last position stands for two seconds more before the
animation starts again. GIF frames last whole hundredths of a second,
and browsers slow down frames of 0.01 seconds or less, so `fps` can be
10, 20, 25 or 50. Each frame takes about 0.05 seconds to draw, so a game
of 60 moves takes about a minute at the defaults. The frames are first
written to a temporary folder as PNG files of about 40 KB each, some 45
MB for such a game, which are removed when the GIF is written.

## See also

[`plot_position()`](https://rafflesia-chess.github.io/rafflesia-r/reference/plot_position.md)
for one position.

## Examples

``` r
file <- tempfile(fileext = ".gif")
rafflesia_games |>
  dplyr::filter(game == 1, ply <= 4) |>
  animate_game(file, seconds = 0.5, fps = 10, size = 240)
unlink(file)
```
