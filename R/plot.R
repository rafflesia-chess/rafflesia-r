#' Draw a chess position
#'
#' Draws the board and the pieces with ggplot2, with arrows for moves if
#' wanted. Drawing needs the ggplot2 package.
#'
#' The plot has alt text for screen readers that lists the pieces, the side
#' to move and the arrows. It can be changed with [ggplot2::labs()]. The
#' pieces were drawn for this package.
#'
#' @param fen One position in Forsyth-Edwards Notation.
#' @param arrows A character vector of moves to draw as arrows, such as
#'   `"e2e4"`. They are not checked against the rules. Missing values are
#'   left out.
#' @param flip If `TRUE`, the board is seen from Black's side.
#'
#' @return A ggplot object, which can be changed with `+`.
#'
#' @examplesIf rlang::is_installed("ggplot2")
#' fen <- "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3"
#' plot_position(fen)
#'
#' best <- analyse_positions(fen, depth = 6)
#' plot_position(fen, arrows = best$move)
#'
#' @export
plot_position <- function(fen, arrows = NULL, flip = FALSE) {
  rlang::check_installed("ggplot2", reason = "to draw positions.")
  if (!rlang::is_string(fen) || is.na(fen)) {
    rlang::abort("`fen` must be one position, given as a string.")
  }
  if (!rlang::is_bool(flip)) {
    rlang::abort("`flip` must be `TRUE` or `FALSE`.")
  }
  problem <- ask_engine("evaluate", fen)$error
  if (!is.null(problem)) {
    rlang::abort(problem)
  }
  arrows <- read_arrows(arrows)
  board <- read_board(fen)
  upright <- if (flip) -1 else 1
  shapes <- board |>
    dplyr::inner_join(pieces, by = "piece", suffix = c("", "_shape"), relationship = "many-to-many") |>
    dplyr::mutate(
      x = x + (x_shape - 0.5) * piece_size * upright,
      y = y + (y_shape - 0.5) * piece_size * upright,
      fill = board_colours[paste(side, part, sep = "_")],
      shape = square * 100 + layer
    )
  edge <- \(scale, labels) {
    scale(breaks = 1:8, labels = labels, expand = c(0, 0), transform = if (flip) "reverse" else "identity")
  }

  ggplot2::ggplot(tibble::tibble(x = rep(1:8, 8), y = rep(1:8, each = 8)), ggplot2::aes(x, y)) +
    ggplot2::geom_tile(ggplot2::aes(fill = board_colours[dplyr::if_else((x + y) %% 2 == 0, "dark", "light")])) +
    ggplot2::geom_polygon(ggplot2::aes(group = shape, fill = fill), data = shapes) +
    ggplot2::geom_segment(
      ggplot2::aes(xend = x_end, yend = y_end),
      data = arrows, colour = board_colours[["arrow"]], linewidth = 1.5, linejoin = "mitre",
      arrow = ggplot2::arrow(length = ggplot2::unit(0.045, "npc"), type = "closed", angle = 28)
    ) +
    ggplot2::scale_fill_identity() +
    edge(ggplot2::scale_x_continuous, letters[1:8]) +
    edge(ggplot2::scale_y_continuous, 1:8) +
    ggplot2::coord_fixed() +
    ggplot2::labs(x = NULL, y = NULL, alt = describe_board(fen, board, arrows)) +
    ggplot2::theme_minimal() +
    ggplot2::theme(panel.grid = ggplot2::element_blank())
}

piece_size <- 0.75

piece_names <- c(k = "king", q = "queen", r = "rook", b = "bishop", n = "knight", p = "pawn")

board_colours <- c(
  light = "#f3ead0", dark = "#cf8f84", arrow = "#1f5f8b",
  White_rim = "#0b0b0a", White_body = "#ffffff", White_shade = "#c9cbbd", White_detail = "#0b0b0a",
  Black_rim = "#ffffff", Black_body = "#573f43", Black_shade = "#1d1214", Black_detail = "#f3ead0"
)

read_board <- function(fen) {
  letters_on <- fen |>
    stringr::str_extract("\\S+") |>
    stringr::str_remove_all("/") |>
    stringr::str_replace_all("\\d", \(n) strrep(" ", as.integer(n))) |>
    stringr::str_split_1("")
  tibble::tibble(square = 1:64, letter = letters_on, x = rep(1:8, 8), y = rep(8:1, each = 8)) |>
    dplyr::filter(letter != " ") |>
    dplyr::mutate(
      piece = stringr::str_to_lower(letter),
      side = dplyr::if_else(letter == piece, "Black", "White")
    )
}

side_to_move <- function(fen) {
  if (stringr::str_detect(fen, "^\\s*\\S+\\s+w")) "White" else "Black"
}

read_arrows <- function(arrows, call = rlang::caller_env()) {
  arrows <- if (is.null(arrows)) character() else as_text(arrows, "arrows", call)
  arrows <- arrows[!is.na(arrows)]
  wrong <- stringr::str_subset(arrows, "^([a-h][1-8]){2}[nbrq]?$", negate = TRUE)
  if (length(wrong) > 0) {
    rlang::abort(
      c("`arrows` must be moves such as \"e2e4\".", x = paste0("Not a move: ", toString(wrong, width = 80))),
      call = call
    )
  }
  place <- \(at, values) match(stringr::str_sub(arrows, at, at), values)
  tibble::tibble(
    move = arrows, x = place(1, letters), y = place(2, 1:8), x_end = place(3, letters), y_end = place(4, 1:8)
  )
}

describe_board <- function(fen, board, arrows) {
  sides <- purrr::map_chr(c("White", "Black"), \(colour) {
    own <- board |>
      dplyr::filter(side == colour) |>
      dplyr::arrange(match(piece, names(piece_names)), x, y)
    paste0(colour, ": ", paste0(piece_names[own$piece], " ", letters[own$x], own$y, collapse = ", "), ".")
  })
  paste(c(
    "A chess position.", sides, paste(side_to_move(fen), "is to move."),
    if (nrow(arrows) > 0) paste0("Arrows: ", toString(arrows$move), ".")
  ), collapse = " ")
}
