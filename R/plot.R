#' Draw a chess position
#'
#' Draws the board and the pieces with ggplot2, with arrows for moves and an
#' evaluation bar if wanted. Drawing needs ggplot2 4.0.0 or later.
#'
#' The plot has alt text for screen readers that lists the pieces, the side
#' to move, the arrows and the expected score of the bar. It can be changed
#' with [ggplot2::labs()]. The pieces were drawn for this package, and the
#' board has the colours and proportions of the one on the engine's page,
#' <https://rafflesia-chess.github.io>.
#'
#' @param fen One position in Forsyth-Edwards Notation.
#' @param arrows A character vector of moves to draw as arrows. Moves in UCI
#'   notation, such as `"e2e4"`, are not checked against the rules, so they
#'   can show plans or threats of either side. Moves in standard algebraic
#'   notation, such as `"e4"`, must be legal in the position. Missing values
#'   are left out.
#' @param flip If `TRUE`, the board is seen from Black's side.
#' @param score White's expected score from [expected_score()], drawn as a
#'   bar to the right of the board in the colours of the pieces, light from
#'   White's side up to the score and dark above it, with the score written
#'   below in the colour of the theme's text, which
#'   `theme(geom = element_geom(ink = ))` changes for dark backgrounds. `NULL`,
#'   the default, draws no bar.
#'
#' @return A ggplot object, which can be changed with `+`.
#'
#' @examplesIf rlang::is_installed("ggplot2", version = "4.0.0")
#' fen <- "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3"
#' plot_position(fen)
#'
#' best <- analyse_positions(fen, depth = 6)
#' plot_position(fen, arrows = best$move, score = expected_score(best$cp, best$mate, fen))
#'
#' @export
plot_position <- function(fen, arrows = NULL, flip = FALSE, score = NULL) {
  check_ggplot2()
  if (!rlang::is_string(fen) || is.na(fen)) {
    rlang::abort("`fen` must be one position, given as a string.")
  }
  if (!rlang::is_bool(flip)) {
    rlang::abort("`flip` must be `TRUE` or `FALSE`.")
  }
  check_number(score, 1, least = 0, optional = TRUE)
  problem <- ask_engine("evaluate", fen)$error
  if (!is.null(problem)) {
    rlang::abort(problem)
  }
  arrows <- read_arrows(arrows, fen)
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
  bar_x <- 4.5 + upright * (4 + bar_gap + c(0, bar_width))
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
  label <- \(data, ...) {
    ggplot2::geom_text(
      ggplot2::aes(x, y, label = label, hjust = hjust, vjust = vjust, ...),
      data = data, size = 2.6, fontface = "bold", inherit.aes = FALSE
    )
  }
  score_label <- if (!is.null(score)) {
    label(tibble::tibble(x = mean(bar_x), y = 4.5 - upright * (4 + bar_gap), label = format_score(score), hjust = 0.5, vjust = 1))
  }
  arrow <- \(colour, width) {
    ggplot2::geom_segment(
      ggplot2::aes(xend = x_end, yend = y_end),
      data = arrows, colour = colour, linewidth = width, linejoin = "mitre", lineend = "square",
      arrow = ggplot2::arrow(length = ggplot2::unit(0.045, "npc"), type = "closed", angle = 28)
    )
  }
  along <- \(scale) scale(transform = if (flip) "reverse" else "identity")
  frames <- dplyr::bind_rows(
    tibble::tibble(xmin = 0.5, xmax = 8.5, ymin = 0.5, ymax = 8.5, fill = NA_character_),
    if (!is.null(score)) {
      split_at_score(
        tibble::tibble(xmin = min(bar_x), xmax = max(bar_x)), score, 0.5, 8.5,
        c(White = board_colours[["White_body"]], Black = board_colours[["Black_body"]])
      )
    }
  )

  ggplot2::ggplot(tibble::tibble(x = rep(1:8, 8), y = rep(1:8, each = 8)), ggplot2::aes(x, y)) +
    ggplot2::geom_tile(ggplot2::aes(fill = board_colours[shade_of(x, y)])) +
    ggplot2::geom_polygon(ggplot2::aes(group = shape, fill = fill), data = shapes) +
    label(coordinates, colour = colour) +
    arrow(board_colours[["outline"]], 2.6) +
    arrow(board_colours[["arrow"]], 1.4) +
    ggplot2::geom_rect(
      ggplot2::aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax, fill = fill),
      data = frames, colour = board_colours[["outline"]], linewidth = 0.4, inherit.aes = FALSE
    ) +
    score_label +
    ggplot2::scale_fill_identity() +
    ggplot2::scale_colour_identity() +
    along(ggplot2::scale_x_continuous) +
    along(ggplot2::scale_y_continuous) +
    ggplot2::coord_fixed(expand = FALSE, clip = "off") +
    ggplot2::labs(alt = describe_board(fen, board, arrows, score)) +
    ggplot2::theme_void() +
    ggplot2::theme(
      plot.title = ggplot2::element_text(margin = ggplot2::margin(b = 8)),
      plot.margin = ggplot2::margin(8, 8, if (is.null(score)) 8 else 18, 8)
    )
}

piece_size <- 0.82

coordinate_gap <- 0.05

bar_gap <- 0.12

bar_width <- 0.3

piece_names <- c(k = "king", q = "queen", r = "rook", b = "bishop", n = "knight", p = "pawn")

page_colours <- c(
  pale = "#e4e7d8", moss = "#356b45", canopy = "#173a29", spot = "#f3ead0", sap = "#b3b5a6", soot = "#2b2823",
  char = "#0b0b0a", pollen = "#e3ad72"
)

paint <- function(names) {
  purrr::map_chr(names, \(name) page_colours[[name]])
}

board_colours <- paint(c(
  light = "pale", dark = "moss", arrow = "pollen", outline = "char",
  White_rim = "char", White_body = "spot", White_shade = "sap", White_detail = "sap",
  Black_rim = "char", Black_body = "soot", Black_shade = "char", Black_detail = "char"
))

side_colours <- paint(c(White = "spot", "1-0" = "spot", "1/2-1/2" = "sap", "0-1" = "char", Black = "char"))

split_at_score <- function(data, score, low = 0, high = 1, colours = side_colours) {
  at <- low + (high - low) * score
  dplyr::bind_rows(
    White = dplyr::mutate(data, ymin = !!low, ymax = !!at),
    Black = dplyr::mutate(data, ymin = !!at, ymax = !!high),
    .id = "side"
  ) |>
    dplyr::mutate(fill = unname(colours[side]))
}

format_score <- function(score) {
  sprintf("%.2f", score)
}

shade_of <- function(x, y) {
  dplyr::if_else((x + y) %% 2 == 0, "dark", "light")
}

read_board <- function(fen) {
  letters_on <- fen |>
    fen_field(1) |>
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
  dplyr::if_else(fen_field(fen, 2) == "w", "White", "Black")
}

read_arrows <- function(arrows, fen, call = rlang::caller_env()) {
  arrows <- if (is.null(arrows)) character() else as_vector(arrows, "arrows", call = call)
  arrows <- arrows[!is.na(arrows)]
  uci <- dplyr::if_else(
    stringr::str_detect(arrows, paste0("^", uci_pattern, "$")), arrows, suppressWarnings(to_uci(fen, arrows))
  )
  wrong <- arrows[is.na(uci) | stringr::str_detect(uci, " ")]
  if (length(wrong) > 0) {
    rlang::abort(
      c(
        "`arrows` must be moves such as \"e2e4\", or legal moves such as \"e4\".",
        x = paste0("Not a move: ", toString(wrong, width = 80))
      ),
      call = call
    )
  }
  place <- \(at, values) match(stringr::str_sub(uci, at, at), values)
  tibble::tibble(
    move = arrows, x = place(1, letters), y = place(2, 1:8), x_end = place(3, letters), y_end = place(4, 1:8)
  )
}

describe_board <- function(fen, board, arrows, score = NULL) {
  sides <- purrr::map_chr(c("White", "Black"), \(colour) {
    own <- board |>
      dplyr::filter(side == colour) |>
      dplyr::arrange(match(piece, names(piece_names)), x, y)
    paste0(colour, ": ", paste0(piece_names[own$piece], " ", letters[own$x], own$y, collapse = ", "), ".")
  })
  paste(c(
    "A chess position.", sides, paste(side_to_move(fen), "is to move."),
    if (nrow(arrows) > 0) paste0("Arrows: ", toString(arrows$move), "."),
    if (!is.null(score)) paste0("Evaluation bar: White's expected score is ", format_score(score), ".")
  ), collapse = " ")
}
