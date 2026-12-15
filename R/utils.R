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
  fields <- sprintf("^(?:\\S+ ){%d}(\\S+(?: \\S+){%d})", first - 1, last - first)
  stringr::str_match(stringr::str_squish(fen), fields)[, 2]
}

position_key <- function(fen) {
  fen_field(fen, 1, 3)
}

uci_pattern <- "[a-h][1-8][a-h][1-8][nbrq]?"

is_uci <- function(moves) {
  stringr::str_detect(moves, paste0("^", uci_pattern, "$"))
}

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

check_one_of <- function(x, choices, arg = rlang::caller_arg(x), call = rlang::caller_env()) {
  if (length(x) != 1 || !is.atomic(x) || is.character(x) != is.character(choices) || !x %in% choices) {
    rlang::abort(paste0("`", arg, "` must be ", in_words(choices, "or"), "."), call = call)
  }
}

check_theme <- function(theme, call = rlang::caller_env()) {
  check_one_of(theme, names(palette), call = call)
}

check_text <- function(x, what, arg = rlang::caller_arg(x), call = rlang::caller_env()) {
  if (!is_text(x) || x == "") {
    rlang::abort(paste0("`", arg, "` must be ", what, ", given as a string."), call = call)
  }
}

check_bool <- function(x, arg = rlang::caller_arg(x), call = rlang::caller_env()) {
  if (!rlang::is_bool(x)) {
    rlang::abort(paste0("`", arg, "` must be `TRUE` or `FALSE`."), call = call)
  }
}

check_columns <- function(data, columns, call = rlang::caller_env()) {
  if (!is.data.frame(data) || !all(columns %in% names(data))) {
    rlang::abort(paste0("`data` must be a data frame with the columns ", in_words(columns), "."), call = call)
  }
}

in_words <- function(words, and = "and") {
  named <- paste0("`", words, "`")
  if (length(named) == 1) {
    return(named)
  }
  paste(c(toString(utils::head(named, -1)), utils::tail(named, 1)), collapse = paste0(" ", and, " "))
}

read_per_position <- function(values, positions, fits, arg, what, call = rlang::caller_env()) {
  if (is.null(values)) {
    return(rep(NA, positions))
  }
  if (length(values) != positions || !fits(values)) {
    rlang::abort(paste0("`", arg, "` must be ", what, if (positions > 1) " for each position", "."), call = call)
  }
  values
}

check_file <- function(file, call = rlang::caller_env()) {
  check_text(file, "the path of the file to write", call = call)
  if (!dir.exists(dirname(file))) {
    rlang::abort(paste0("The folder of `file` does not exist: ", dirname(file), "."), call = call)
  }
}

is_file <- function(path) {
  file.exists(path) && !dir.exists(path)
}

is_dark <- function(colour) {
  colSums(grDevices::col2rgb(colour) * c(0.299, 0.587, 0.114)) < 128
}

is_text <- function(x) {
  rlang::is_string(x) && !is.na(x)
}

what_is <- function(x) {
  if (is.null(x)) "`NULL`" else if (is.data.frame(x)) "a data frame" else paste("an object of class", class(x)[1])
}

ggplot2_version <- "4.0.0"

check_ggplot2 <- function() {
  rlang::check_installed("ggplot2", version = ggplot2_version, reason = "for drawing.")
}
