#' Another chess engine
#'
#' Describes a chess engine that speaks the Universal Chess Interface (UCI),
#' such as 'Stockfish', so that [analyse_positions()] can use it in place of
#' 'Rafflesia'. The engine has to be installed on the computer, where it
#' runs without a connection to the internet. Running it needs the package
#' processx.
#'
#' @param command The path to the engine's program, or its name when the
#'   program is on the search path, such as `"stockfish"`.
#' @param args Arguments for the program, as a character vector.
#' @param options Options of the engine as a named list, such as
#'   `list(Hash = 64)`. Each is set when the engine starts.
#'
#' @return A list of class `rafflesia_engine` with the command, the arguments
#'   and the options, for the argument `engine` of [analyse_positions()] and
#'   [engine_version()].
#'
#' @examplesIf nzchar(Sys.which("stockfish")) && rlang::is_installed("processx")
#' stockfish <- uci_engine("stockfish", options = list(Hash = 32))
#' engine_version(stockfish)
#' analyse_positions("6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1", depth = 12, engine = stockfish)
#'
#' @export
uci_engine <- function(command, args = character(), options = list()) {
  check_text(command, "the path to the engine's program")
  single <- \(value) rlang::is_scalar_atomic(value) && !is.na(value)
  if (!is.list(options) || (length(options) > 0 && !rlang::is_named(options)) || !all(purrr::map_lgl(options, single))) {
    rlang::abort("`options` must be a named list of single values, such as `list(Hash = 64)`.")
  }
  structure(list(command = command, args = as_vector(args, "args"), options = options), class = "rafflesia_engine")
}

start_uci <- function(engine, call = rlang::caller_env()) {
  if (rlang::is_string(engine)) {
    engine <- uci_engine(engine)
  }
  if (!inherits(engine, "rafflesia_engine")) {
    rlang::abort("`engine` must be `NULL` for 'Rafflesia', or another engine from `uci_engine()`.", call = call)
  }
  rlang::check_installed("processx", reason = "to run another engine.", call = call)
  path <- if (is_file(engine$command)) normalizePath(engine$command) else unname(Sys.which(engine$command))
  if (!nzchar(path)) {
    rlang::abort(paste0("Cannot find the engine `", engine$command, "`."), call = call)
  }
  process <- processx::process$new(path, engine$args, stdin = "|", stdout = "|", stderr = NULL)
  heard <- character()
  tell <- \(...) process$write_input(paste0(..., "\n"))
  plain <- \(number) format(number, scientific = FALSE)
  listen <- function(until, seconds = Inf) {
    started <- Sys.time()
    repeat {
      at <- match(TRUE, stringr::str_detect(heard, until))
      if (!is.na(at)) {
        said <- heard[seq_len(at)]
        heard <<- heard[-seq_len(at)]
        return(said)
      }
      if (!process$is_alive() && !process$is_incomplete_output()) {
        rlang::abort(paste0("The engine `", engine$command, "` stopped."), call = call)
      }
      if (difftime(Sys.time(), started, units = "secs") > seconds) {
        process$kill()
        rlang::abort(paste0("`", engine$command, "` did not answer as a UCI engine."), call = call)
      }
      process$poll_io(200)
      heard <<- c(heard, process$read_output_lines())
    }
  }
  tell("uci")
  name <- listen("^uciok", seconds = 10) |>
    stringr::str_subset("^id name ") |>
    stringr::str_remove("^id name ")
  purrr::iwalk(engine$options, \(value, option) {
    tell("setoption name ", option, " value ", if (is.logical(value)) tolower(value) else plain(value))
  })
  ready <- \() {
    tell("isready")
    listen("^readyok")
  }
  ready()
  list(
    name = c(name, engine$command)[1],
    ask = function(order, fen, moves, depth, ms) {
      played <- ask_engine("line", fen, moves)
      if (!is.null(played$error) || played$finished) {
        return(ask_engine(order, fen, moves, depth, ms))
      }
      tell("ucinewgame")
      ready()
      tell("position fen ", played$fens[1], if (length(played$uci) > 0) paste(c(" moves", played$uci), collapse = " "))
      tell("go depth ", depth, if (ms > 0) paste0(" movetime ", plain(ms)))
      read_info(listen("^bestmove"), side_to_move(utils::tail(played$fens, 1)))
    },
    stop = function() {
      if (process$is_alive()) {
        tell("quit")
        process$wait(1000)
        process$kill()
      }
    }
  )
}

read_info <- function(said, side) {
  scored <- stringr::str_subset(said, "^info .*\\bscore (cp|mate) ") |>
    stringr::str_subset("\\b(lowerbound|upperbound|multipv (?!1\\b)\\d+)\\b", negate = TRUE)
  if (length(scored) == 0) {
    return(list(error = "The engine gave no evaluation."))
  }
  field <- \(name) as.numeric(stringr::str_match(scored, paste0("\\b", name, " (-?\\d+)"))[, 2])
  line <- stringr::str_match(scored, paste0("\\bpv ((?:", uci_pattern, "\\s*)+)"))[, 2]
  depth <- field("depth")
  kept <- !duplicated(depth, fromLast = TRUE)
  depths <- list(
    cp = towards_white(side) * field("score cp"),
    mate = towards_white(side) * field("score mate"),
    depth = depth,
    nodes = field("nodes"),
    line = purrr::map_chr(line, \(moves) paste(utils::head(split_moves(moves), 8), collapse = " "))
  ) |>
    purrr::map(\(values) values[kept])
  c(purrr::map(depths, \(values) utils::tail(values, 1)), list(depths = depths))
}
