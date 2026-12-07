as_text <- function(x, arg, call = rlang::caller_env()) {
  if (!is.character(x) && !is.factor(x) && !(is.logical(x) && all(is.na(x)))) {
    rlang::abort(paste0("`", arg, "` must be a character vector, not ", what_is(x), "."), call = call)
  }
  as.character(x)
}

as_moves <- function(moves, call = rlang::caller_env()) {
  if (is.list(moves) && !is.data.frame(moves)) {
    return(purrr::map_chr(moves, \(m) {
      m <- if (is.null(m)) character() else as_text(m, "moves", call)
      if (anyNA(m)) NA else paste(m, collapse = " ")
    }))
  }
  as_text(moves, "moves", call)
}

check_number <- function(x, most, whole = FALSE, optional = FALSE, arg = rlang::caller_arg(x),
                         call = rlang::caller_env()) {
  if (optional && is.null(x)) {
    return(invisible())
  }
  if (!rlang::is_bare_numeric(x, n = 1) || is.na(x) || x < 1 || x > most || (whole && x != round(x))) {
    range <- if (is.finite(most)) paste("from 1 to", most) else "of at least 1"
    rlang::abort(paste0("`", arg, "` must be one ", if (whole) "whole ", "number ", range, "."), call = call)
  }
}

what_is <- function(x) {
  if (is.data.frame(x)) "a data frame" else paste("an object of class", class(x)[1])
}
