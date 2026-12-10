#' Read games in PGN
#'
#' Reads chess games in Portable Game Notation (PGN), the format in which
#' chess websites and programs export games, into a tibble with one row for
#' each position.
#'
#' @details
#' Each game gives a row for the position before each move and one for the
#' position at its end, as in [rafflesia_games], so the positions can go
#' straight into [analyse_positions()]. The moves are played by the rules
#' from the standard starting position, or from the tag `FEN` when a game has
#' one. Only the moves of the game itself are read: variations in brackets,
#' comments before the first move and annotation glyphs other than the six
#' marks of moves are left out.
#'
#' A game with a move that is not legal gives one row of missing values, with
#' one warning that names the games. Files can be in UTF-8 or in Latin-1, the
#' character set of the PGN standard.
#'
#' @param file The path to a PGN file, which can be compressed with gzip,
#'   bzip2 or xz, or a connection.
#'
#' @return A tibble with one row for each position:
#' \describe{
#'   \item{game}{The number of the game in the file, from 1.}
#'   \item{event, site, date, round, white, black, result}{The seven tags
#'     that every game in PGN has. `result` is a factor with the levels
#'     `"1-0"`, `"1/2-1/2"` and `"0-1"`, and `NA` for an unfinished game.}
#'   \item{Other tags}{In snake case, in the order in which they first
#'     appear, such as `white_elo` for the tag `WhiteElo`. Tags that end in
#'     `Elo` are whole numbers, the others text.}
#'   \item{ply}{The number of half moves played before the position,
#'     starting at 0.}
#'   \item{fen}{The position in Forsyth-Edwards Notation.}
#'   \item{played}{The move played in the position, in UCI notation, or `NA`
#'     at the end of the game.}
#'   \item{san}{The same move in standard algebraic notation.}
#'   \item{mark_pgn}{The mark of the move: `"!!"`, `"!"`, `"!?"`, `"?!"`,
#'     `"?"` or `"??"`, written after the move or as the glyphs `$1` to `$6`
#'     of the PGN standard, or `NA`.}
#'   \item{comment}{The comment on the move, without the clock and the
#'     evaluation.}
#'   \item{clock}{The time left on the clock of the side that played the
#'     move, in seconds, from the command `[%clk]` that Lichess and Chess.com
#'     write in the comments.}
#'   \item{cp_pgn, mate_pgn}{The evaluation of the position from the command
#'     `[%eval]`, which Lichess writes in the comments of analysed games, on
#'     the scale of `cp` and `mate` in [analyse_positions()]: hundredths of a
#'     pawn and moves to mate, positive when White is better. The comment
#'     after a move evaluates the position after it, so the evaluation is in
#'     the row of that position and can be compared with an analysis of
#'     `fen`.}
#' }
#' Tags that a game does not have, and the values that PGN uses for unknown
#' tags, `"?"` and `"????.??.??"`, are `NA`.
#'
#' @seealso [write_pgn()] to write games and [opening_of()] to name their
#'   openings.
#'
#' @examples
#' games <- read_pgn(system.file("extdata", "rafflesia_games.pgn", package = "rafflesia"))
#' games
#'
#' games |>
#'   dplyr::filter(game == 1) |>
#'   dplyr::mutate(evaluate_positions(fen))
#'
#' @export
read_pgn <- function(file) {
  if (!inherits(file, "connection") && !(rlang::is_string(file) && file.exists(file))) {
    rlang::abort("`file` must be the path to a PGN file or a connection.")
  }
  lines <- readLines(file, encoding = "UTF-8", warn = FALSE)
  latin <- !validUTF8(lines)
  lines[latin] <- iconv(lines[latin], "latin1", "UTF-8")
  lines <- stringr::str_remove(lines, "^\ufeff")
  lines <- lines[!stringr::str_starts(lines, "%") & stringr::str_trim(lines) != ""]
  tag <- stringr::str_match(lines, "^\\s*\\[\\s*(\\w+)\\s+\"((?:[^\"\\\\]|\\\\.)*)\"\\s*\\]\\s*$")
  is_tag <- !is.na(tag[, 1])
  rows <- tibble::tibble(
    game = cumsum(is_tag & !dplyr::lag(is_tag, default = FALSE) | seq_along(lines) == 1),
    line = lines,
    name = tag[, 2],
    value = stringr::str_replace_all(tag[, 3], "\\\\(.)", "\\1")
  )
  games <- tibble::tibble(game = seq_len(max(c(0L, rows$game))))
  tags <- dplyr::filter(rows, !is.na(name))
  starts <- dplyr::filter(tags, name == "FEN")
  moves <- read_movetext(dplyr::filter(rows, is.na(name)))
  replayed <- games |>
    dplyr::left_join(dplyr::summarise(moves, moves = paste(token[kind == "move"], collapse = " "), .by = game), "game") |>
    dplyr::mutate(
      fen = dplyr::coalesce(starts$value[match(game, starts$game)], start_fen),
      moves = dplyr::coalesce(moves, "")
    ) |>
    dplyr::select(fen, moves) |>
    play_games()
  notes <- moves |>
    dplyr::filter(kind == "comment", move > 0) |>
    dplyr::summarise(text = paste(stringr::str_remove_all(token, "^[{;]|\\}$"), collapse = " "), .by = c(game, move))
  clock <- stringr::str_match(notes$text, "\\[%clk\\s+(\\d+):(\\d+):(\\d+(?:\\.\\d+)?)\\]")[, -1, drop = FALSE]
  comments <- tibble::tibble(
    game = notes$game,
    ply = notes$move - 1L,
    comment = dplyr::na_if(stringr::str_squish(stringr::str_remove_all(notes$text, "\\[%(clk|eval)[^\\]]*\\]")), ""),
    clock = as.vector(matrix(as.numeric(clock), ncol = 3) %*% c(3600, 60, 1))
  )
  marks <- moves |>
    dplyr::filter(kind != "comment", move > 0) |>
    dplyr::mutate(mark_pgn = dplyr::coalesce(
      mark_field(stringr::str_extract(token, "[!?]+$"), "mark"),
      mark_field(as.integer(stringr::str_match(token, "^\\$(\\d+)$")[, 2]), "mark", by = "nag")
    )) |>
    dplyr::filter(!is.na(mark_pgn)) |>
    dplyr::distinct(game, move, .keep_all = TRUE) |>
    dplyr::transmute(game, ply = move - 1L, mark_pgn)
  evaluation <- stringr::str_match(notes$text, "\\[%eval\\s+(#)?([+-]?\\d+(?:\\.\\d*)?)(?:,\\d+)?\\]")
  mates <- !is.na(evaluation[, 2])
  evaluations <- tibble::tibble(
    game = notes$game,
    ply = notes$move,
    cp_pgn = as.integer(dplyr::if_else(mates, NA, round(100 * as.numeric(evaluation[, 3])))),
    mate_pgn = as.integer(dplyr::if_else(mates, evaluation[, 3], NA))
  )
  positions <- tibble::tibble(
    game = rep(games$game, lengths(replayed$fens)),
    ply = sequence(lengths(replayed$fens)) - 1L,
    fen = as.character(unlist(replayed$fens)),
    played = as.character(unlist(purrr::map(replayed$uci, \(m) c(m, NA)))),
    san = as.character(unlist(purrr::map(replayed$san, \(m) c(m, NA))))
  ) |>
    dplyr::left_join(marks, c("game", "ply")) |>
    dplyr::left_join(comments, c("game", "ply")) |>
    dplyr::mutate(dplyr::across(c(mark_pgn, comment, clock), \(x) dplyr::if_else(is.na(played), NA, x))) |>
    dplyr::left_join(evaluations, c("game", "ply"))
  ended <- dplyr::filter(moves, kind == "result") |>
    dplyr::distinct(game, .keep_all = TRUE)
  read_tags(tags, games, ended) |>
    vctrs::vec_slice(positions$game) |>
    dplyr::bind_cols(positions[-1])
}

play_games <- function(games, outcome = "are `NA` in the result") {
  ask_each(
    games, "line",
    as_row = \(found) tibble::tibble(fens = listed(found$fens), uci = listed(found$uci), san = listed(found$san)),
    missing = tibble::tibble(fens = list(NA_character_), uci = list(character()), san = list(character())),
    what = c(games = "Game"), outcome = outcome
  )
}

read_movetext <- function(rows) {
  text <- dplyr::summarise(rows, text = paste(line, collapse = "\n"), .by = game)
  found <- stringr::str_extract_all(text$text, "\\{[^}]*\\}|;[^\\n]*|[()]|[^\\s{}();]+")
  tibble::tibble(game = rep(text$game, lengths(found)), token = as.character(unlist(found))) |>
    dplyr::mutate(level = cumsum(token == "(") - cumsum(token == ")") + (token == ")"), .by = game) |>
    dplyr::filter(level == 0) |>
    dplyr::mutate(
      kind = dplyr::case_when(
        stringr::str_detect(token, "^[{;]") ~ "comment",
        token %in% c(results, "*") ~ "result",
        stringr::str_detect(token, "^(\\$\\d+|[!?]+)$") ~ "glyph",
        .default = "move"
      ),
      token = dplyr::if_else(kind == "move", stringr::str_remove(token, "^\\d*\\.+"), token)
    ) |>
    dplyr::filter(token != "") |>
    dplyr::mutate(move = cumsum(kind == "move"), .by = game)
}

read_tags <- function(tags, games, ended) {
  tags <- tags |>
    dplyr::filter(!name %in% c("FEN", "SetUp")) |>
    dplyr::mutate(column = tag_column(name)) |>
    dplyr::filter(!column %in% c("game", position_columns))
  columns <- unique(c(names(seven_tags), tags$column))
  tags <- dplyr::filter(tags, !value %in% seven_tags)
  values <- purrr::map(rlang::set_names(columns), \(column) {
    these <- tags[tags$column == column, ]
    these$value[match(games$game, these$game)]
  })
  values$result <- factor(dplyr::coalesce(values$result, ended$token[match(games$game, ended$game)]), levels = results)
  tibble::tibble(games, !!!values) |>
    dplyr::mutate(dplyr::across(dplyr::ends_with("_elo"), \(x) as.integer(dplyr::if_else(stringr::str_detect(x, "^\\d+$"), x, NA))))
}

#' Write games in PGN
#'
#' Writes games from a table with one row for each position, such as one
#' from [read_pgn()] or [rafflesia_games], to a file in Portable Game
#' Notation (PGN), which chess websites and programs can import.
#'
#' @details
#' The moves of each game are played by the rules from its first position
#' and written in standard algebraic notation, whichever notation `played`
#' has. A game whose first position is not the standard starting position
#' gets the tags `SetUp` and `FEN`. Games with a move that is not legal are
#' left out, with one warning that names them, and so are games whose first
#' position is missing.
#'
#' Columns with one value in each game become tags, named as in PGN:
#' `white_elo` becomes `WhiteElo` and `eco` becomes `ECO`. The seven tags
#' that every game must have come first, with `"?"` where they are missing,
#' and a missing `result` is written as `"*"`. Other columns that change
#' within a game are left out.
#'
#' @param data A data frame with one row for each position, in the order of
#'   play, and the columns `game`, `fen` and `played`, the move played in
#'   each position in UCI or standard algebraic notation, with `NA` at the end
#'   of the game. Columns `mark_pgn`, `comment`, `clock`, `cp_pgn` and
#'   `mate_pgn`, as from [read_pgn()], are written with the moves: the marks as
#'   the glyphs `$1` to `$6` of the PGN standard, the rest as comments. Marks
#'   from [judge_moves()] are written with `dplyr::mutate(mark_pgn = mark)`.
#' @param file The path of the file to write.
#'
#' @return `data`, invisibly.
#'
#' @examples
#' file <- tempfile(fileext = ".pgn")
#' rafflesia_games |>
#'   dplyr::filter(game <= 2) |>
#'   write_pgn(file)
#' readLines(file, n = 15)
#' unlink(file)
#'
#' @export
write_pgn <- function(data, file) {
  check_columns(data, c("game", "fen", "played"))
  check_file(file)
  data <- tibble::as_tibble(data)
  given <- \(column) data[[column]] %||% rep(NA, nrow(data))
  moves <- tibble::tibble(
    game = data$game, played = data$played, mark = given("mark_pgn"), comment = given("comment"),
    clock = given("clock"), cp = given("cp_pgn"), mate = given("mate_pgn")
  ) |>
    dplyr::mutate(dplyr::across(c(cp, mate), dplyr::lead), .by = game) |>
    dplyr::filter(!is.na(played)) |>
    dplyr::mutate(note = write_note(mark, comment, clock, cp, mate), .keep = "none", .by = game)
  games <- data |>
    dplyr::summarise(fen = dplyr::first(fen), moves = paste(stats::na.omit(played), collapse = " "), .by = game)
  replayed <- play_games(games[c("fen", "moves")], outcome = "are left out")
  candidates <- setdiff(names(data), c("game", position_columns))
  candidates <- candidates[stringr::str_detect(candidates, "^[A-Za-z]\\w*$") & !purrr::map_lgl(data[candidates], is.list)]
  constant <- data |>
    dplyr::summarise(dplyr::across(dplyr::all_of(candidates), dplyr::n_distinct), .by = game) |>
    dplyr::select(-game) |>
    purrr::map_lgl(\(counts) all(counts == 1))
  tags <- data |>
    dplyr::distinct(game, .keep_all = TRUE) |>
    dplyr::select(dplyr::all_of(candidates[constant])) |>
    dplyr::mutate(dplyr::across(dplyr::everything(), as.character))
  defaults <- purrr::map(seven_tags, \(default) rep(default, nrow(games)))
  tags <- dplyr::bind_cols(
    purrr::imap(defaults, \(default, column) dplyr::coalesce(tags[[column]], default)) |> tibble::as_tibble(),
    tags[setdiff(names(tags), names(seven_tags))]
  )
  tag_names <- column_tag(names(tags))
  text <- purrr::pmap(
    list(seq_len(nrow(games)), replayed$fens, replayed$san, split(moves$note, factor(moves$game, unique(games$game)))),
    \(i, fens, san, note) {
      if (anyNA(fens)) {
        return(NULL)
      }
      start <- if (fens[1] == start_fen) character() else c(SetUp = "1", FEN = fens[1])
      values <- c(rlang::set_names(unlist(tags[i, ]), tag_names), start)
      values <- values[!is.na(values)]
      c(
        paste0("[", names(values), " \"", stringr::str_replace_all(values, "([\\\\\"])", "\\\\\\1"), "\"]"),
        "",
        stringr::str_wrap(write_movetext(fens, san, note, tags$result[i]), width = 79, whitespace_only = TRUE) |>
          stringr::str_replace_all("(\\[%\\w+)\u00a0", "\\1 ") |>
          stringr::str_split_1("\n"),
        ""
      )
    }
  )
  connection <- file(file, open = "w", encoding = "UTF-8")
  on.exit(close(connection))
  writeLines(as.character(unlist(text)), connection)
  invisible(data)
}

write_note <- function(mark, comment, clock, cp, mate) {
  nag <- mark_field(mark, "nag")
  clock <- as.numeric(clock)
  whole <- floor(clock)
  time <- sprintf(
    "%d:%02d:%02d%s", whole %/% 3600, whole %% 3600 %/% 60, whole %% 60,
    stringr::str_remove_all(sprintf("%.3f", clock - whole), "^0|\\.?0+$")
  )
  command <- \(name, value) dplyr::if_else(is.na(value), "", paste0("[%", name, "\u00a0", value, "]"))
  evaluation <- dplyr::case_when(!is.na(mate) ~ paste0("#", mate), !is.na(cp) ~ as.character(cp / 100))
  note <- paste(
    stringr::str_squish(dplyr::coalesce(as.character(comment), "")), command("eval", evaluation),
    command("clk", dplyr::if_else(is.na(clock), NA, time))
  ) |>
    stringr::str_replace_all(" {2,}", " ") |>
    trimws(whitespace = " ")
  paste0(dplyr::if_else(is.na(nag), "", paste0(" $", nag)), dplyr::if_else(note == "", "", paste0(" { ", note, " }")))
}

write_movetext <- function(fens, san, note, result) {
  before <- fens[seq_along(san)]
  after_note <- c(TRUE, note != "")[seq_along(san)]
  number <- dplyr::case_when(
    fen_field(before, 2) == "w" ~ paste0(fen_field(before, 6), ". "),
    after_note ~ paste0(fen_field(before, 6), "... "),
    .default = ""
  )
  paste(c(paste0(number, san, note), result), collapse = " ")
}

start_fen <- "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

results <- c("1-0", "1/2-1/2", "0-1")

seven_tags <- c(event = "?", site = "?", date = "????.??.??", round = "?", white = "?", black = "?", result = "*")

position_columns <- c("ply", "fen", "played", "san", "mark_pgn", "comment", "clock", "cp_pgn", "mate_pgn")

tag_acronyms <- c("eco", "fen", "utc")

tag_column <- function(tag) {
  tag |>
    stringr::str_replace_all("([a-z0-9])([A-Z])", "\\1_\\2") |>
    stringr::str_replace_all("([A-Z]+)([A-Z][a-z])", "\\1_\\2") |>
    stringr::str_to_lower()
}

column_tag <- function(column) {
  purrr::map_chr(stringr::str_split(column, "_"), \(parts) {
    paste(dplyr::if_else(parts %in% tag_acronyms, stringr::str_to_upper(parts), stringr::str_to_title(parts)), collapse = "")
  })
}
