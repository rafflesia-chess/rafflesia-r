as_vector <- function(x, arg, kind = "character", call = rlang::caller_env()) {
  fits <- if (kind == "character") is.character(x) || is.factor(x) else is.numeric(x)
  if (!fits && !(is.logical(x) && all(is.na(x)))) {
    rlang::abort(paste0("`", arg, "` must be a ", kind, " vector, not ", what_is(x), "."), call = call)
  }
  as.vector(x, kind)
}

as_moves <- function(moves, call = rlang::caller_env()) {
  if (is.list(moves) && !is.data.frame(moves)) {
    return(purrr::map_chr(moves, \(m) {
      m <- if (is.null(m)) character() else as_vector(m, "moves", call = call)
      if (anyNA(m)) NA else paste(m, collapse = " ")
    }))
  }
  as_vector(moves, "moves", call = call)
}

fen_field <- function(fen, first, last = first) {
  stringr::word(stringr::str_squish(fen), first, last)
}

uci_pattern <- "[a-h][1-8][a-h][1-8][nbrq]?"

split_moves <- function(text) {
  moves <- stringr::str_split_1(stringr::str_squish(dplyr::coalesce(text, "")), " ")
  moves[moves != ""]
}

check_number <- function(x, most, least = 1, whole = FALSE, optional = FALSE, arg = rlang::caller_arg(x),
                         call = rlang::caller_env()) {
  if (optional && is.null(x)) {
    return(invisible())
  }
  if (!rlang::is_bare_numeric(x, n = 1) || is.na(x) || x < least || x > most || (whole && x != round(x))) {
    range <- if (is.finite(most)) paste("from", least, "to", most) else paste("of at least", least)
    rlang::abort(paste0("`", arg, "` must be one ", if (whole) "whole ", "number ", range, "."), call = call)
  }
}

what_is <- function(x) {
  if (is.data.frame(x)) "a data frame" else paste("an object of class", class(x)[1])
}

ggplot2_version <- "4.0.0"

check_ggplot2 <- function() {
  rlang::check_installed("ggplot2", version = ggplot2_version, reason = "for drawing.")
}
