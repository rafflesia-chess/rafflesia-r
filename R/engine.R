engine_env <- new.env(parent = emptyenv())

ask_engine <- function(order, ...) {
  if (is.null(engine_env$context)) {
    context <- V8::v8()
    purrr::walk(
      c("rafflesia.js", "bridge.js"),
      \(file) context$source(system.file("js", file, package = "rafflesia", mustWork = TRUE))
    )
    engine_env$context <- context
  }
  engine_env$context$call(paste0("bridge.", order), ...)
}

ask_strictly <- function(order, ..., call = rlang::caller_env()) {
  found <- ask_engine(order, ...)
  if (!is.null(found$error)) {
    rlang::abort(found$error, call = call)
  }
  found
}

positions_of <- function(fen, call = rlang::caller_env()) {
  tibble::tibble(fen = as_vector(fen, "fen", call = call))
}

with_moves <- function(fen, moves, call = rlang::caller_env()) {
  fen <- positions_of(fen, call)$fen
  moves <- as_moves(moves, call)
  if (length(fen) != length(moves) && length(fen) != 1 && length(moves) != 1) {
    rlang::abort(c(
      "`moves` must have one element for each position.",
      x = paste0("There are ", length(fen), " positions and ", length(moves), " sequences of moves."),
      i = "Write the moves of one position in one string, such as \"e2e4 e7e5\"."
    ), call = call)
  }
  tibble::tibble(fen = fen, moves = moves)
}

ask_each <- function(positions, order, ..., as_row, missing, ask = ask_engine, what = c(positions = "Row"),
                     outcome = "are `NA` in the result", labels = seq_len(nrow(positions))) {
  distinct <- vctrs::vec_unique(positions)
  each <- vctrs::vec_match(positions, distinct)
  found <- purrr::pmap(
    unname(as.list(distinct)),
    \(...) if (!anyNA(c(...))) ask(order, ...),
    ...,
    .progress = paste("Going through", names(what))
  )
  warn_unread(purrr::map_chr(found, \(x) x$error %||% NA)[each], what, outcome, labels)
  rows <- found |>
    purrr::map(\(x) if (is.null(x) || !is.null(x$error)) missing else as_row(x)) |>
    purrr::list_rbind(ptype = missing[0, ])
  dplyr::bind_cols(positions["fen"], vctrs::vec_slice(rows, each))
}

play_moves <- function(positions, ...) {
  ask_each(
    positions, "line",
    as_row = \(found) tibble::tibble(fens = listed(found$fens), uci = listed(found$uci), san = listed(found$san)),
    missing = tibble::tibble(fens = list(NA_character_), uci = list(NA_character_), san = list(NA_character_)),
    ...
  )
}

warn_unread <- function(errors, what, outcome, labels, shown = 5) {
  unread <- which(!is.na(errors))
  if (length(unread) == 0) {
    return(invisible())
  }
  rows <- utils::head(unread, shown)
  rlang::warn(c(
    paste0(length(unread), " of ", length(errors), " ", names(what), " could not be read and ", outcome, "."),
    rlang::set_names(paste0(what, " ", labels[rows], ": ", stringr::str_trunc(errors[rows], 120)), "x"),
    if (length(unread) > shown) {
      c(i = paste0("The other ", tolower(what), "s are ", toString(labels[unread[-seq_len(shown)]], width = 200), "."))
    }
  ))
}

listed <- function(values) {
  list(as.character(unlist(values)))
}

#' Version of the engine
#'
#' Gives the release of 'Rafflesia' that is part of the package, or the name
#' and version of another engine. Results can change from one release to the
#' next, so report it with your analysis.
#'
#' @param engine `NULL` for 'Rafflesia', or another engine from
#'   [uci_engine()].
#'
#' @return A string, such as `"0.7.0"` for 'Rafflesia' or
#'   `"Stockfish 19"` for another engine.
#'
#' @examples
#' engine_version()
#'
#' @export
engine_version <- function(engine = NULL) {
  if (is.null(engine)) {
    return(ask_engine("version"))
  }
  session <- start_uci(engine)
  on.exit(session$stop())
  session$name
}
