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
#' one. The first variation in brackets after a move is read into
#' `line_pgn`; variations inside variations, comments before the first move
#' and annotation glyphs other than the six marks of moves are left out.
#'
#' A game with a move that is not legal gives one row of missing values, and
#' a variation with a move that is not legal gives `NA` in `line_pgn`, each
#' with one warning that names them. Games of Chess960 and other variants
#' cannot be read. Files can be in UTF-8 or in Latin-1, the character set of
#' the PGN standard. A result such as `1-0` ends a game, so games without
#' tags are read too.
#'
#' @param file The path to a PGN file, which can be compressed with gzip,
#'   bzip2 or xz, a ZIP file with PGN files, or a connection.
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
#'   \item{spent}{The time the move took, in seconds: the clock of the side
#'     after its previous move, minus `clock`, plus the increment of the tag
#'     `TimeControl`, such as 2 in `"180+2"`. It is `NA` for the first move
#'     of each side, which Lichess does not time, and when the clocks or a
#'     `TimeControl` of this form are missing.}
#'   \item{cp_pgn, mate_pgn}{The evaluation of the position from the command
#'     `[%eval]`, which Lichess writes in the comments of analysed games, on
#'     the scale of `cp` and `mate` in [analyse_positions()]: hundredths of a
#'     pawn and moves to mate, positive when White is better. The comment
#'     after a move evaluates the position after it, so the evaluation is in
#'     the row of that position and can be compared with an analysis of
#'     `fen`.}
#'   \item{line_pgn}{The first variation given for the move in `played`, as
#'     a list of character vectors of moves in UCI notation that start from
#'     `fen`, like `line` in [analyse_positions()]. Empty where there is no
#'     variation.}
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
  if (!inherits(file, "connection") && !(rlang::is_string(file) && is_file(file))) {
    rlang::abort("`file` must be the path to a PGN file or a connection.")
  }
  rows <- split_games(read_text(file))
  games <- tibble::tibble(game = seq_len(max(c(0L, rows$game))))
  tags <- dplyr::filter(rows, !is.na(name))
  starts <- dplyr::filter(tags, name == "FEN")
  timing <- dplyr::filter(tags, name == "TimeControl")
  increment <- dplyr::if_else(
    stringr::str_detect(timing$value, "^\\d+(\\+\\d+)?$"),
    as.numeric(dplyr::coalesce(stringr::str_match(timing$value, "\\+(\\d+)$")[, 2], "0")),
    NA
  )
  tokens <- read_movetext(dplyr::filter(rows, is.na(name)))
  moves <- dplyr::filter(tokens, level == 0)
  replayed <- games |>
    dplyr::left_join(dplyr::summarise(moves, moves = paste(token[kind == "move"], collapse = " "), .by = game), "game") |>
    dplyr::mutate(
      fen = dplyr::coalesce(starts$value[match(game, starts$game)], start_fen),
      moves = dplyr::coalesce(moves, "")
    ) |>
    dplyr::select(fen, moves) |>
    play_moves(what = c(games = "Game"))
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
  by_position <- \(moves) as.character(unlist(purrr::map2(replayed$fens, moves, \(fens, m) c(m, NA)[seq_along(fens)])))
  positions <- tibble::tibble(
    game = rep(games$game, lengths(replayed$fens)),
    ply = sequence(lengths(replayed$fens)) - 1L,
    fen = as.character(unlist(replayed$fens)),
    played = by_position(replayed$uci),
    san = by_position(replayed$san)
  ) |>
    dplyr::left_join(marks, c("game", "ply")) |>
    dplyr::left_join(comments, c("game", "ply")) |>
    dplyr::mutate(dplyr::across(c(mark_pgn, comment, clock), \(x) dplyr::if_else(is.na(played), NA, x))) |>
    dplyr::mutate(side = side_to_move(fen)) |>
    dplyr::mutate(spent = dplyr::lag(clock) - clock + increment[match(game, timing$game)], .by = c(game, side)) |>
    dplyr::select(-side) |>
    dplyr::left_join(evaluations, c("game", "ply"))
  positions$line_pgn <- read_variations(tokens, positions)
  ended <- dplyr::filter(moves, kind == "result") |>
    dplyr::distinct(game, .keep_all = TRUE)
  read_tags(tags, games, ended) |>
    vctrs::vec_slice(positions$game) |>
    dplyr::bind_cols(positions[-1])
}

read_text <- function(file, call = rlang::caller_env()) {
  if (inherits(file, "connection") || !identical(readBin(file, "raw", 4), as.raw(c(0x50, 0x4b, 0x03, 0x04)))) {
    return(readLines(file, encoding = "UTF-8", warn = FALSE))
  }
  inside <- stringr::str_subset(utils::unzip(file, list = TRUE)$Name, stringr::regex("\\.pgn$", ignore_case = TRUE))
  if (length(inside) == 0) {
    rlang::abort("The ZIP file `file` holds no PGN file.", call = call)
  }
  as.character(unlist(purrr::map(inside, \(name) readLines(unz(file, name), encoding = "UTF-8", warn = FALSE))))
}

split_games <- function(lines) {
  latin <- !validUTF8(lines)
  lines[latin] <- iconv(lines[latin], "latin1", "UTF-8")
  lines <- stringr::str_remove(lines, "^\ufeff")
  ends_in_comment <- vctrs::vec_fill_missing(stringr::str_extract(lines, "[{}](?=[^{}]*$)")) %in% "{"
  escaped <- stringr::str_starts(lines, "%") & !dplyr::lag(ends_in_comment, default = FALSE)
  kept <- !escaped & stringr::str_trim(lines) != ""
  lines <- lines[kept]
  tag <- stringr::str_match(lines, "^\\s*\\[\\s*(\\w+)\\s+\"((?:\\\\.|(?!\"\\s*\\]).)*)\"\\s*\\]\\s*$")
  is_tag <- !is.na(tag[, 1])
  closing <- !is_tag & !ends_in_comment[kept] & stringr::str_extract(lines, "\\S+(?=\\s*$)") %in% result_tokens
  tibble::tibble(
    game = cumsum(is_tag & !dplyr::lag(is_tag, default = FALSE) | dplyr::lag(closing, default = FALSE) | seq_along(lines) == 1),
    line = lines,
    name = tag[, 2],
    value = stringr::str_replace_all(tag[, 3], "\\\\([\"\\\\])", "\\1")
  )
}

read_movetext <- function(rows, call = rlang::caller_env()) {
  text <- dplyr::summarise(rows, text = paste(line, collapse = "\n"), .by = game)
  found <- stringr::str_extract_all(text$text, "\\{[^}]*\\}|;[^\\n]*|[()]|[^\\s{}();]+")
  tokens <- tibble::tibble(game = rep(text$game, lengths(found)), token = as.character(unlist(found))) |>
    dplyr::mutate(level = cumsum(token == "(") - cumsum(token == ")"), level = level - pmin(0, cummin(level)), .by = game)
  unclosed <- dplyr::filter(dplyr::slice_tail(tokens, n = 1, by = game), level > 0)$game
  if (length(unclosed) > 0) {
    rlang::warn(paste0(
      "A bracket is not closed in ", if (length(unclosed) == 1) "game " else "games ", toString(unclosed),
      ", so the moves after it are read as a variation."
    ), call = call)
  }
  tokens |>
    dplyr::mutate(level = level + (token == ")")) |>
    dplyr::filter(level <= 1) |>
    dplyr::mutate(
      kind = dplyr::case_when(
        token %in% c("(", ")") ~ "bracket",
        stringr::str_detect(token, "^[{;]") ~ "comment",
        token %in% result_tokens ~ "result",
        stringr::str_detect(token, "^(\\$\\d+|[!?]+)$") ~ "glyph",
        .default = "move"
      ),
      token = dplyr::if_else(kind == "move", stringr::str_remove(token, "^\\d*\\.+"), token)
    ) |>
    dplyr::filter(token != "") |>
    dplyr::mutate(move = cumsum(kind == "move" & level == 0), branch = cumsum(token == "(" & level == 1), .by = game)
}

read_variations <- function(tokens, positions) {
  branches <- tokens |>
    dplyr::filter(level == 1, kind == "move", move > 0) |>
    dplyr::filter(branch == dplyr::first(branch), .by = c(game, move)) |>
    dplyr::summarise(moves = paste(token, collapse = " "), .by = c(game, move))
  at <- match(paste(branches$game, branches$move - 1L), paste(positions$game, positions$ply))
  branches <- branches[!is.na(at), ]
  at <- at[!is.na(at)]
  played <- play_moves(
    tibble::tibble(fen = positions$fen[at], moves = branches$moves),
    what = c(variations = "Variation"), labels = variation_labels(branches$game, branches$move)
  )
  lines <- rep(list(character()), nrow(positions))
  lines[at] <- played$uci
  lines
}

variation_labels <- function(game, half) {
  paste0("in game ", game, " at half move ", half)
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
  values$result <- dplyr::coalesce(
    factor(values$result, results), factor(ended$token[match(games$game, ended$game)], results)
  )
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
#' position is missing. Variations with a move that is not legal are left
#' out in the same way.
#'
#' Columns with one value in each game become tags, named as in PGN:
#' `white_elo` becomes `WhiteElo` and `eco` becomes `ECO`. The seven tags
#' that every game must have come first, with `"?"` where they are missing,
#' and a missing `result` is written as `"*"`. Dates are written as in
#' PGN, such as `"2026.11.27"`. Other columns that change within a game are
#' left out. The character `}`, which ends a comment in PGN, is left out of
#' comments. The file is in UTF-8.
#'
#' @param data A data frame with one row for each position, in the order of
#'   play, and the columns `game`, `fen` and `played`, the move played in
#'   each position in UCI or standard algebraic notation, with `NA` at the end
#'   of the game. Columns `mark_pgn`, `comment`, `clock`, `cp_pgn`, `mate_pgn`
#'   and `line_pgn`, as from [read_pgn()], are written with the moves: the
#'   marks as the glyphs `$1` to `$6` of the PGN standard, the variations in
#'   brackets after the moves they replace, the rest as comments. After
#'   [analyse_positions()] and [judge_moves()], `dplyr::mutate(cp_pgn = cp,
#'   mate_pgn = mate, mark_pgn = mark)` writes the analysis, and
#'   `line_pgn = dplyr::if_else(is.na(mark), list(character()), line)` adds
#'   the engine's line after each marked move, as Lichess does.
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
  if (anyNA(data$game)) {
    rlang::abort("`game` must name the game of each row, without missing values.")
  }
  if (!all(is.na(data[["result"]]) | data[["result"]] %in% result_tokens)) {
    rlang::abort(paste0("`result` must be ", in_words(result_tokens, "or"), ", or `NA`."))
  }
  rows <- tibble::as_tibble(data)
  given <- \(column) rows[[column]] %||% rep(NA, nrow(rows))
  moves <- tibble::tibble(
    game = rows$game, played = rows$played, mark = given("mark_pgn"), comment = given("comment"),
    clock = given("clock"), cp = given("cp_pgn"), mate = given("mate_pgn"),
    variation = write_variations(rows$game, rows$fen, rows$played, given("line_pgn"))
  ) |>
    dplyr::mutate(dplyr::across(c(cp, mate), dplyr::lead), .by = game) |>
    dplyr::filter(!is.na(played)) |>
    dplyr::mutate(note = paste0(write_note(mark, comment, clock, cp, mate), variation), .keep = "none", .by = game)
  games <- rows |>
    dplyr::summarise(fen = dplyr::first(fen), moves = paste(played[!is.na(played)], collapse = " "), .by = game)
  replayed <- play_moves(games[c("fen", "moves")], what = c(games = "Game"), outcome = "are left out")
  candidates <- setdiff(names(rows), c("game", position_columns))
  candidates <- candidates[stringr::str_detect(candidates, "^[A-Za-z]\\w*$") & !purrr::map_lgl(rows[candidates], is.list)]
  constant <- rows |>
    dplyr::summarise(dplyr::across(dplyr::all_of(candidates), dplyr::n_distinct), .by = game) |>
    dplyr::select(-game) |>
    purrr::map_lgl(\(counts) all(counts == 1))
  tags <- rows |>
    dplyr::distinct(game, .keep_all = TRUE) |>
    dplyr::select(dplyr::all_of(candidates[constant])) |>
    dplyr::mutate(dplyr::across(dplyr::everything(), tag_value))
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
  writeLines(enc2utf8(as.character(unlist(text))), file, useBytes = TRUE)
  invisible(data)
}

tag_value <- function(values) {
  if (inherits(values, "Date")) format(values, "%Y.%m.%d") else as.character(values)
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
    stringr::str_squish(stringr::str_remove_all(dplyr::coalesce(as.character(comment), ""), "\\}")), command("eval", evaluation),
    command("clk", dplyr::if_else(is.na(clock), NA, time))
  ) |>
    stringr::str_replace_all(" {2,}", " ") |>
    trimws(whitespace = " ")
  paste0(dplyr::if_else(is.na(nag), "", paste0(" $", nag)), dplyr::if_else(note == "", "", paste0(" { ", note, " }")))
}

write_variations <- function(game, fen, played, lines) {
  moves <- as_moves(lines)
  wanted <- !is.na(played) & !is.na(moves) & moves != ""
  half <- dplyr::mutate(tibble::tibble(game = game), half = dplyr::row_number(), .by = game)$half
  played <- play_moves(
    tibble::tibble(fen = fen[wanted], moves = moves[wanted]),
    what = c(variations = "Variation"), outcome = "are left out", labels = variation_labels(game[wanted], half[wanted])
  )
  text <- character(length(fen))
  text[wanted] <- purrr::map2_chr(played$fens, played$san, \(fens, san) {
    if (anyNA(fens)) "" else paste0(" (", write_movetext(fens, san, character(length(san))), ")")
  })
  text
}

write_movetext <- function(fens, san, note, result = NULL) {
  before <- fens[seq_along(san)]
  after_note <- c(TRUE, note != "")[seq_along(san)]
  number <- dplyr::case_when(
    side_to_move(before) == "White" ~ paste0(fen_field(before, 6), ". "),
    after_note ~ paste0(fen_field(before, 6), "... "),
    .default = ""
  )
  paste(c(paste0(number, san, note), result), collapse = " ")
}

start_fen <- "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

results <- c("1-0", "1/2-1/2", "0-1")

result_tokens <- c(results, "*")

seven_tags <- c(event = "?", site = "?", date = "????.??.??", round = "?", white = "?", black = "?", result = "*")

position_columns <- c(
  "ply", "fen", "played", "san", "mark_pgn", "comment", "clock", "spent", "cp_pgn", "mate_pgn", "line_pgn"
)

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
