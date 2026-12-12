example_pgn <- system.file("extdata", "rafflesia_games.pgn", package = "rafflesia")
example <- read_pgn(example_pgn)
# Six games from https://database.lichess.org/standard/lichess_db_standard_rated_2026-11.pgn.zst (CC0), without names and links
lichess_pgn <- test_path("fixtures", "lichess.pgn")

local_pgn <- function(text = character(), env = parent.frame()) {
  file <- withr::local_tempfile(fileext = ".pgn", .local_envir = env)
  writeLines(enc2utf8(text), file, useBytes = TRUE)
  file
}

expect_round_trip <- function(games, env = parent.frame()) {
  file <- local_pgn(env = env)
  expect_invisible(write_pgn(games, file))
  expect_identical(read_pgn(file), games)
  file
}

tricky <- c(
  "\ufeff[Event \"Rated blitz\"]",
  "[Site \"https://lichess.org/abc\"]",
  "[Date \"2026.01.02\"]",
  "[Round \"-\"]",
  "[White \"Alice \\\"A\\\" \\\\ B\"]",
  "[Black \"Bob\"]",
  "[Result \"1-0\"]",
  "[WhiteElo \"1500\"]",
  "[BlackElo \"?\"]",
  "[UTCDate \"2026.01.02\"]",
  "[ECO \"C20\"]",
  "",
  "% a line for programs",
  "1. e4 { [%clk 0:03:00] } 1... e5 { (a {comment) [%clk 0:02:59.5] } 2. Qh5?! (2. Nf3 Nc6 {inner}",
  "(2... d6)) 2... Nc6 $6 3. Bc4 Nf6?? 4.Qxf7# { Checkmate } 1-0",
  "",
  "[Event \"Endgame\"]",
  "[SetUp \"1\"]",
  "[FEN \"4k3/8/8/8/8/8/8/R3K3 b Q - 3 40\"]",
  "",
  "40... Kd7 41. O-O-O+ Ke6 ; to the end of the line",
  "*",
  "",
  "[Event \"Broken\"]",
  "",
  "1. e4 e5 2. Ke3 1/2-1/2"
)

test_that("the example file has the example games", {
  expect_equal(nrow(example), nrow(rafflesia_games))
  shared <- c("game", "ply", "fen", "played", "san", "result")
  expect_identical(example[shared], rafflesia_games[shared])
  expect_named(example, c("game", "event", "site", "date", "round", "white", "black", "result", position_columns))
})

test_that("games come back unchanged after writing", {
  for (games in list(example, read_pgn(local_pgn(tricky[1:15][-9])), read_pgn(lichess_pgn))) {
    file <- expect_round_trip(games)
  }
  expect_match(readLines(file), "^1. d4 \\{ \\[%eval 0.15\\] \\[%clk 0:03:00\\] \\}", all = FALSE)
})

test_that("tags, comments, clocks and variations are read", {
  expect_warning(games <- read_pgn(local_pgn(tricky)), "1 of 3 games could not be read.*Game 3: Not a legal move: Ke3, half move 3")
  first <- dplyr::filter(games, game == 1)
  expect_equal(first$san, c("e4", "e5", "Qh5", "Nc6", "Bc4", "Nf6", "Qxf7#", NA))
  expect_equal(first$white[1], "Alice \"A\" \\ B")
  expect_equal(first$white_elo[1], 1500L)
  expect_equal(first$black_elo[1], NA_integer_)
  expect_equal(first$round[1], "-")
  expect_equal(first$clock, c(180, 179.5, rep(NA, 6)))
  expect_equal(first$comment, c(NA, "(a {comment)", NA, NA, NA, NA, "Checkmate", NA))
  expect_equal(first$mark_pgn, c(NA, NA, "?!", "?!", NA, "??", NA, NA))
  expect_named(games, c("game", "event", "site", "date", "round", "white", "black", "result", "white_elo", "black_elo", "utc_date", "eco", position_columns))
  second <- dplyr::filter(games, game == 2)
  expect_equal(second$fen[1], "4k3/8/8/8/8/8/8/R3K3 b Q - 3 40")
  expect_equal(second$san, c("Kd7", "O-O-O+", "Ke6", NA))
  expect_equal(second$comment[3], "to the end of the line")
  expect_equal(as.character(games$result[c(1, 9, 13)]), c("1-0", NA, "1/2-1/2"))
  expect_equal(games$event[13], "Broken")
  expect_true(is.na(games$fen[13]))
})

test_that("files without games, tags or moves are read", {
  empty <- read_pgn(local_pgn(character()))
  expect_equal(nrow(empty), 0)
  expect_named(empty, c("game", names(seven_tags), position_columns))
  bare <- read_pgn(local_pgn("1. d4 d5 2. c4 *"))
  expect_equal(bare$played, c("d2d4", "d7d5", "c2c4", NA))
  expect_equal(bare$result, factor(rep(NA, 4), levels = results))
  tags_only <- read_pgn(local_pgn(c("[Event \"Nothing\"]", "[Result \"*\"]")))
  expect_equal(tags_only$fen, start)
})

test_that("compressed files and connections are read", {
  file <- withr::local_tempfile(fileext = ".pgn.gz")
  connection <- gzfile(file, "w")
  writeLines(readLines(example_pgn), connection)
  close(connection)
  expect_identical(read_pgn(file), example)
  expect_identical(read_pgn(file(example_pgn)), example)
  expect_error(read_pgn("no-such-file.pgn"), "`file` must be the path to a PGN file")
  expect_error(read_pgn(1), "`file` must be the path to a PGN file")
})

test_that("games are written with tags, numbers and notes", {
  file <- local_pgn()
  rafflesia_games |>
    dplyr::filter(game == 1) |>
    dplyr::mutate(white_elo = 2000L, eco = "C65", cp = ply, comment = dplyr::if_else(ply == 1, "a note", NA), clock = 60.25) |>
    write_pgn(file)
  lines <- readLines(file)
  expect_equal(lines[1:7], c("[Event \"?\"]", "[Site \"?\"]", "[Date \"????.??.??\"]", "[Round \"?\"]", "[White \"?\"]", "[Black \"?\"]", "[Result \"0-1\"]"))
  expect_equal(lines[8:11], c("[Opening \"Ruy Lopez\"]", "[DepthWhite \"3\"]", "[DepthBlack \"6\"]", "[WhiteElo \"2000\"]"))
  expect_true(all(nchar(lines) <= 79))
  expect_no_match(lines, "\\[%\\w+$|^[^\\[]*\\]|\u00a0")
  movetext <- paste(lines, collapse = " ")
  expect_match(movetext, "1. e4 { [%clk 0:01:00.25] } 1... e5 { a note [%clk 0:01:00.25] } 2. Nf3", fixed = TRUE)
  expect_no_match(movetext, "Cp|ECO \"C65\"\\]\\s*\\[Eco")
  expect_match(movetext, "[ECO \"C65\"]", fixed = TRUE)
})

test_that("marks of moves are read in both notations and written as glyphs", {
  games <- read_pgn(local_pgn("1. e4! e5 $2 2. Nf3 $146 Nc6!? (2... d6?? 3. d4 $3) 3. Bb5 $1 $14 *"))
  expect_equal(games$mark_pgn, c("!", "?", NA, "!?", "!", NA))
  file <- expect_round_trip(games)
  expect_equal(readLines(file)[9], "1. e4 $1 1... e5 $2 2. Nf3 Nc6 $5 (2... d6 3. d4) 3. Bb5 $1 *")
})

test_that("games from other positions get their position, and illegal games are left out", {
  file <- local_pgn()
  games <- tibble::tibble(
    game = c(1, 1, 2, 2, 3, 3),
    fen = c(checkmated, NA, mate_in_1, NA, start, NA),
    played = c(NA, NA, "Ra8", NA, "e2e5", NA)
  )
  expect_warning(write_pgn(games[1:6, ], file), "1 of 3 games could not be read and are left out.*Game 3: Not a legal move: e2e5")
  written <- read_pgn(file)
  expect_equal(unique(written$game), 1:2)
  expect_equal(written$fen[c(1, 2)], c(checkmated, mate_in_1))
  expect_equal(written$san[2], "Ra8#")
  expect_match(readLines(file)[8:9], "SetUp|FEN", all = TRUE)
  expect_equal(written$result, factor(rep(NA, 3), levels = results))
})

test_that("wrong arguments for writing give plain errors", {
  expect_error(write_pgn(rafflesia_games["fen"], tempfile()), "the columns `game`, `fen` and `played`")
  expect_error(write_pgn(1, tempfile()), "the columns `game`, `fen` and `played`")
  expect_error(write_pgn(rafflesia_games, NA_character_), "`file` must be the path")
  expect_error(write_pgn(rafflesia_games, ""), "`file` must be the path")
  expect_error(write_pgn(rafflesia_games, file.path(tempdir(), "no-such-folder", "x.pgn")), "The folder of `file` does not exist")
  expect_error(write_pgn(dplyr::mutate(rafflesia_games, game = NA), tempfile()), "`game` must name the game of each row")
})

test_that("tags and columns are named after each other", {
  tags <- c("WhiteElo", "UTCDate", "ECO", "ECOUrl", "TimeControl", "SetUp", "WhiteRatingDiff", "PlyCount", "WhiteFideId")
  expect_equal(tag_column(tags), c("white_elo", "utc_date", "eco", "eco_url", "time_control", "set_up", "white_rating_diff", "ply_count", "white_fide_id"))
  expect_equal(column_tag(tag_column(tags)), tags)
})

test_that("files in Latin-1 and with Windows line endings are read", {
  file <- local_pgn()
  writeBin(c(charToRaw("[White \"M"), as.raw(0xfc), charToRaw("ller\"]\n\n1. e4 e5 1-0\n")), file)
  expect_equal(read_pgn(file)$white[1], "M\u00fcller")
  writeBin(charToRaw("[Event \"A\"]\r\n[Result \"*\"]\r\n\r\n1. d4 d5 *\r\n"), file)
  expect_equal(read_pgn(file)$played, c("d2d4", "d7d5", NA))
})

test_that("an empty table gives an empty file", {
  file <- local_pgn()
  write_pgn(rafflesia_games[0, ], file)
  expect_equal(readLines(file), character())
  expect_equal(nrow(read_pgn(file)), 0)
})

test_that("games exported by Lichess are read with their clocks and evaluations", {
  expect_silent(games <- read_pgn(lichess_pgn))
  expect_equal(unique(games$game), 1:6)
  expect_equal(as.character(dplyr::distinct(games, game, result)$result), c("1-0", "0-1", "1-0", "0-1", "1-0", "1/2-1/2"))
  expect_type(games$white_elo, "integer")
  expect_true(all(is.na(games$white)))
  expect_equal(games$san[games$game == 3 & games$ply == 26], "exf8=Q+")
  expect_equal(games$san[games$game == 4 & games$ply == 12], "O-O-O")
  mated <- dplyr::filter(games, game == 2)
  expect_equal(utils::tail(mated$mate_pgn, 2), c(-1L, 0L))
  expect_equal(mated$cp_pgn[1:3], c(NA, 18L, 22L))
  expect_equal(mated$clock[1:3], c(1500, 1500, 1484))
  expect_true(all(is.na(games$cp_pgn[games$game >= 4])))
  expect_equal(games$comment[games$game == 6 & games$ply == 2], "White offers draw")
  expect_equal(sum(!is.na(games$comment)), 1)
})

test_that("evaluations by Lichess are on the side and in the row of the analysis", {
  clear <- read_pgn(lichess_pgn) |>
    dplyr::filter(abs(cp_pgn) >= 300) |>
    dplyr::mutate(analyse_positions(fen, depth = 6))
  expect_gt(nrow(clear), 5)
  expect_equal(sign(dplyr::coalesce(clear$cp, clear$mate)), sign(clear$cp_pgn))
  mates <- dplyr::filter(read_pgn(lichess_pgn), !is.na(mate_pgn))
  expect_equal(analyse_positions(mates$fen, depth = 4)$mate, mates$mate_pgn)
})

test_that("folders are refused, ZIP files read and games without tags told apart", {
  expect_error(read_pgn(tempdir()), "`file` must be the path to a PGN file")
  skip_if_not(nzchar(Sys.which(Sys.getenv("R_ZIPCMD", "zip"))))
  folder <- withr::local_tempdir()
  file.copy(example_pgn, file.path(folder, "games.pgn"))
  writeLines("not a game", file.path(folder, "notes.txt"))
  withr::with_dir(folder, {
    utils::zip("games.zip", c("games.pgn", "notes.txt"), flags = "-q")
    utils::zip("notes.zip", "notes.txt", flags = "-q")
  })
  expect_identical(read_pgn(file.path(folder, "games.zip")), example)
  expect_error(read_pgn(file.path(folder, "notes.zip")), "holds no PGN file")
})

test_that("a result ends a game", {
  untagged <- read_pgn(local_pgn(c("1. e4 e5 1-0", "", "1. d4 d5 2. c4 0-1")))
  expect_equal(untagged$game, rep(1:2, c(3, 4)))
  expect_equal(as.character(untagged$result), rep(c("1-0", "0-1"), c(3, 4)))
})

test_that("the time of each move comes from the clocks and the increment", {
  first <- dplyr::filter(read_pgn(lichess_pgn), game == 1)
  expect_equal(first$time_control[1], "180+2")
  expect_equal(first$spent, c(NA, NA, 2, 2, 10, 1, 19, 6, 7, 4, 2, NA))
  moves <- "1. e4 {[%clk 0:01:00]} e5 {[%clk 0:01:00]} 2. Nf3 {[%clk 0:00:55]} Nc6 2. Bb5 {[%clk 0:00:51]} *"
  expect_equal(read_pgn(local_pgn(c("[TimeControl \"60\"]", "", moves)))$spent, c(NA, NA, 5, NA, 4, NA))
  expect_true(all(is.na(read_pgn(local_pgn(c("[TimeControl \"-\"]", "", moves)))$spent)))
  expect_true(all(is.na(read_pgn(local_pgn(moves))$spent)))
})

test_that("the first variation of each move is read and written back", {
  text <- "1. e4 e5 2. Nf3 (2. Bc4 Nf6 (2... Nc6) 3. d3 { a comment } $1) (2. d4) 2... Nc6 (2... d6?? {x}) 3. Bb5 *"
  games <- read_pgn(local_pgn(text))
  expect_equal(games$line_pgn, list(character(), character(), c("f1c4", "g8f6", "d2d3"), "d7d6", character(), character()))
  expect_true(all(is.na(games$comment) & is.na(games$mark_pgn)))
  file <- expect_round_trip(games)
  expect_match(paste(readLines(file), collapse = " "), "2. Nf3 (2. Bc4 Nf6 3. d3) 2... Nc6 (2... d6) 3. Bb5 *", fixed = TRUE)
})

test_that("comments can run over lines that end in a result or start with %", {
  games <- read_pgn(local_pgn(c("1. e4 { the last game ended 1-0", "and about 50", "% of games do } e5 1-0", "1. d4 *")))
  expect_equal(games$game, c(1, 1, 1, 2, 2))
  expect_equal(games$comment[1], "the last game ended 1-0 and about 50 % of games do")
})

test_that("tags with quotes or backslashes as they are, and results in another form, are read", {
  games <- read_pgn(local_pgn(c("[White \"Smith, \"Jack\" J\"]", "[Site \"C:\\games\"]", "[Result \"1/2\"]", "", "1. e4 1/2-1/2")))
  expect_equal(nrow(games), 2)
  expect_equal(games$white[1], "Smith, \"Jack\" J")
  expect_equal(games$site[1], "C:\\games")
  expect_equal(as.character(games$result[1]), "1/2-1/2")
})

test_that("what is written can be read again", {
  file <- local_pgn()
  game <- tibble::tibble(
    game = 1, date = as.Date("2026-11-27"), white = "Ivani\u0161evi\u0107", fen = c(start, after_e4), played = c("e2e4", NA),
    comment = c("a } b", NA)
  )
  withr::with_locale(c(LC_CTYPE = "C"), write_pgn(game, file))
  back <- read_pgn(file)
  expect_equal(back$date[1], "2026.11.27")
  expect_equal(back$white[1], "Ivani\u0161evi\u0107")
  expect_equal(back$comment[1], "a b")
  expect_identical(withVisible(write_pgn(as.data.frame(game), file))$value, as.data.frame(game))
  expect_error(write_pgn(dplyr::mutate(game, result = "White"), file), "`result` must be `1-0`, `1/2-1/2`, `0-1` or `*`, or `NA`.", fixed = TRUE)
})

test_that("brackets without a partner are read safely", {
  expect_equal(read_pgn(local_pgn("1. e4 ) e5 2. Nf3 *"))$san, c("e4", "e5", "Nf3", NA))
  expect_warning(unclosed <- read_pgn(local_pgn("1. e4 (1. d4 d5 2. c4 e5 *")), "A bracket is not closed in game 1")
  expect_equal(unclosed$san, c("e4", NA))
  expect_equal(unclosed$line_pgn[[1]], c("d2d4", "d7d5", "c2c4", "e7e5"))
})

test_that("variations that are not legal are named and left out", {
  expect_warning(
    games <- read_pgn(local_pgn(c("1. e4 e5 2. Nf3 (2. Nf6) Nc6 *", "", "1. d4 (1. d5) *"))),
    "2 of 2 variations could not be read.*Variation in game 1 at half move 3: Not a legal move: Nf6.*Variation in game 2 at half move 1"
  )
  expect_equal(games$line_pgn[c(3, 6)], list(NA_character_, NA_character_))
  file <- local_pgn()
  games$line_pgn[[1]] <- "e2e5"
  expect_warning(write_pgn(games, file), "1 of 1 variations could not be read and are left out.*in game 1 at half move 1")
  expect_equal(readLines(file)[9], "1. e4 e5 2. Nf3 Nc6 *")
})

test_that("an analysis is written with the engine's line after each marked move", {
  file <- local_pgn()
  analysed <- rafflesia_games |>
    dplyr::filter(game == 3, ply <= 10) |>
    dplyr::mutate(analyse_positions(fen, depth = 3), cp_pgn = cp, mate_pgn = mate, mark_pgn = dplyr::if_else(ply == 4, "?", NA)) |>
    dplyr::mutate(line_pgn = dplyr::if_else(is.na(mark_pgn), list(character()), line))
  write_pgn(analysed, file)
  back <- read_pgn(file)
  expect_equal(back$line_pgn[1:11], analysed$line_pgn)
  expect_equal(back$mark_pgn[5], "?")
  expect_equal(back$cp_pgn[2:11], analysed$cp[2:11])
})
