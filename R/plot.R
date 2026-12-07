#' Draw a chess position
#'
#' Draws the board and the pieces with ggplot2, with arrows for moves if
#' wanted. Drawing needs the ggplot2 package.
#'
#' The plot has alt text for screen readers that lists the pieces, the side
#' to move and the arrows. It can be changed with [ggplot2::labs()]. The
#' pieces were drawn for this package, and the board has the colours and
#' proportions of the one on the engine's page,
#' <https://rafflesia-chess.github.io>.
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
  corner <- if (flip) 8L else 1L
  inside <- 0.5 - coordinate_gap
  coordinates <- dplyr::bind_rows(
    tibble::tibble(x = corner, y = 1:8, label = as.character(1:8), across = -1, up = 1),
    tibble::tibble(x = 1:8, y = corner, label = letters[1:8], across = 1, up = -1)
  ) |>
    dplyr::mutate(
      colour = board_colours[shade_of(x, y + 1)],
      x = x + across * inside * upright,
      y = y + up * inside * upright,
      hjust = (across + 1) / 2,
      vjust = (up + 1) / 2
    )
  arrow <- \(colour, width) {
    ggplot2::geom_segment(
      ggplot2::aes(xend = x_end, yend = y_end),
      data = arrows, colour = colour, linewidth = width, linejoin = "mitre", lineend = "square",
      arrow = ggplot2::arrow(length = ggplot2::unit(0.045, "npc"), type = "closed", angle = 28)
    )
  }
  along <- \(scale) scale(transform = if (flip) "reverse" else "identity")

  ggplot2::ggplot(tibble::tibble(x = rep(1:8, 8), y = rep(1:8, each = 8)), ggplot2::aes(x, y)) +
    ggplot2::geom_tile(ggplot2::aes(fill = board_colours[shade_of(x, y)])) +
    ggplot2::geom_polygon(ggplot2::aes(group = shape, fill = fill), data = shapes) +
    ggplot2::geom_text(
      ggplot2::aes(label = label, colour = colour, hjust = hjust, vjust = vjust),
      data = coordinates, size = 2.6, fontface = "bold"
    ) +
    arrow(board_colours[["outline"]], 2.6) +
    arrow(board_colours[["arrow"]], 1.4) +
    ggplot2::annotate(
      "rect", xmin = 0.5, xmax = 8.5, ymin = 0.5, ymax = 8.5,
      fill = NA, colour = board_colours[["outline"]], linewidth = 0.4
    ) +
    ggplot2::scale_fill_identity() +
    ggplot2::scale_colour_identity() +
    along(ggplot2::scale_x_continuous) +
    along(ggplot2::scale_y_continuous) +
    ggplot2::coord_fixed(expand = FALSE, clip = "off") +
    ggplot2::labs(alt = describe_board(fen, board, arrows)) +
    ggplot2::theme_void()
}

piece_size <- 0.82

coordinate_gap <- 0.05

piece_names <- c(k = "king", q = "queen", r = "rook", b = "bishop", n = "knight", p = "pawn")

page_colours <- c(
  pale = "#e4e7d8", moss = "#356b45", spot = "#f3ead0", sap = "#b3b5a6", soot = "#2b2823", char = "#0b0b0a",
  pollen = "#e3ad72"
)

board_colours <- c(
  light = "pale", dark = "moss", arrow = "pollen", outline = "char",
  White_rim = "char", White_body = "spot", White_shade = "sap", White_detail = "sap",
  Black_rim = "char", Black_body = "soot", Black_shade = "char", Black_detail = "char"
) |>
  purrr::map_chr(\(name) page_colours[[name]])

shade_of <- function(x, y) {
  dplyr::if_else((x + y) %% 2 == 0, "dark", "light")
}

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
