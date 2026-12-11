engine_env <- new.env(parent = emptyenv())

ask_engine <- function(order, ...) {
  if (is.null(engine_env$context)) {
    context <- V8::v8()
    purrr::walk(
      c("rafflesia-net.js", "bridge.js"),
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

with_moves <- function(fen, moves = NULL, call = rlang::caller_env()) {
  fen <- as_vector(fen, "fen", call = call)
  if (is.null(moves)) {
    return(tibble::tibble(fen = fen))
  }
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
                     outcome = "are `NA` in the result") {
  distinct <- vctrs::vec_unique(positions)
  each <- vctrs::vec_match(positions, distinct)
  found <- purrr::pmap(
    unname(as.list(distinct)),
    \(...) if (!anyNA(c(...))) ask(order, ...),
    ...,
    .progress = paste("Going through", names(what))
  )
  warn_unread(purrr::map_chr(found, \(x) x$error %||% NA)[each], what, outcome)
  rows <- found |>
    purrr::map(\(x) if (is.null(x) || !is.null(x$error)) missing else as_row(x)) |>
    purrr::list_rbind(ptype = missing[0, ])
  dplyr::bind_cols(positions["fen"], vctrs::vec_slice(rows, each))
}

warn_unread <- function(errors, what, outcome, shown = 5) {
  unread <- which(!is.na(errors))
  if (length(unread) == 0) {
    return(invisible())
  }
  rows <- utils::head(unread, shown)
  rlang::warn(c(
    paste0(length(unread), " of ", length(errors), " ", names(what), " could not be read and ", outcome, "."),
    rlang::set_names(paste0(what, " ", rows, ": ", stringr::str_trunc(errors[rows], 120)), "x"),
    if (length(unread) > shown) c(i = paste0("The other ", tolower(what), "s are ", toString(unread[-seq_len(shown)], width = 200), "."))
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
#' @return A string, such as `"0.6.0"` for 'Rafflesia' or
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
