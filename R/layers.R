#' Draw the evaluation over a game
#'
#' Fills the area below White's expected score in White's colour and the
#' area above it in Black's, with a line where the position is even, like
#' the evaluation graph of the engine's page.
#'
#' @details
#' `y` must be White's expected score from [expected_score()], and `x` the
#' half move or the move. Each game needs a plot, a facet or a `group` of its
#' own. [scale_y_eval()] labels the axis in pawns. With
#' `scale_x_continuous(expand = expansion())` and, in facets,
#' `scales = "free_x"`, each graph fills its panel from the first half move
#' to the last.
#'
#' @param mapping,data The aesthetics and the data, as in other ggplot2
#'   layers.
#' @param ... Other arguments of the layer, such as `na.rm` or `alpha`.
#'
#' @return A ggplot2 layer.
#'
#' @seealso [theme_rafflesia()] for the colours of the board around the plot.
#'
#' @examplesIf rlang::is_installed("ggplot2", version = "4.0.0")
#' library(ggplot2)
#'
#' rafflesia_games |>
#'   dplyr::filter(game <= 4) |>
#'   dplyr::mutate(analyse_positions(fen, depth = 4)) |>
#'   ggplot(aes(ply, expected_score(cp, mate, fen))) +
#'   geom_eval() +
#'   scale_x_continuous(expand = expansion()) +
#'   scale_y_eval() +
#'   facet_wrap(vars(game), scales = "free_x") +
#'   theme_rafflesia()
#'
#' @export
geom_eval <- function(mapping = NULL, data = NULL, ...) {
  check_ggplot2()
  bands <- ggplot2::ggproto(
    NULL, ggplot2::Stat,
    required_aes = c("x", "y"),
    compute_group = function(data, scales) {
      if (!all(dplyr::between(data$y, 0, 1), na.rm = TRUE)) {
        rlang::abort("`y` must be White's expected score, from 0 to 1, as from `expected_score()`.")
      }
      dplyr::bind_rows(
        split_at_score(data, data$y),
        dplyr::mutate(data, ymin = 0.5, ymax = 0.5, colour = draw_colour)
      ) |>
        dplyr::mutate(group = 3 * group + match(side, c("White", "Black"), nomatch = 3) - 1, linewidth = 0.3)
    }
  )
  ggplot2::layer(
    stat = bands, geom = "ribbon", mapping = mapping, data = data, position = "identity", params = list(...)
  )
}

#' Evaluation axis
#'
#' Sets the y axis from 0, where Black mates, to 1, where White mates, for
#' White's expected score from [expected_score()], and labels it with
#' evaluations in pawns.
#'
#' @details
#' Each label stands at the expected score of its evaluation, so the axis
#' shrinks large advantages: 2 pawns are at 0.68 and 5 pawns at 0.86.
#'
#' @param name The title of the axis.
#' @param ... Other arguments of [ggplot2::scale_y_continuous()], such as
#'   `position`.
#'
#' @return A ggplot2 scale.
#'
#' @inherit geom_eval examples
#'
#' @export
scale_y_eval <- function(name = "Evaluation", ...) {
  check_ggplot2()
  pawns <- c(-5, -2, 0, 2, 5)
  ggplot2::scale_y_continuous(
    name,
    limits = c(0, 1),
    breaks = expected_score(pawns * 100),
    labels = paste0(dplyr::if_else(pawns > 0, "+", ""), pawns),
    expand = ggplot2::expansion(),
    ...
  )
}

#' Colours of the sides
#'
#' Colours White and Black, and results, in the colours of the pieces on
#' the engine's page: light for `"White"` and `"1-0"`, dark for `"Black"`
#' and `"0-1"`, and grey for a draw, `"1/2-1/2"`. Other values are drawn in
#' `na.value`, grey by default.
#'
#' @param ... Other arguments of [ggplot2::scale_colour_manual()], such as
#'   `name`.
#' @param aesthetics The aesthetics the scale is for.
#'
#' @return A ggplot2 scale.
#'
#' @seealso [theme_rafflesia()], on whose background both colours stand out.
#'
#' @examplesIf rlang::is_installed("ggplot2", version = "4.0.0")
#' library(ggplot2)
#'
#' rafflesia_games |>
#'   dplyr::distinct(game, depth_white, result) |>
#'   ggplot(aes(factor(depth_white), fill = result)) +
#'   geom_bar() +
#'   scale_fill_side() +
#'   labs(x = "Depth of White's search", y = "Games", fill = "Result") +
#'   theme_rafflesia()
#'
#' @export
scale_colour_side <- function(..., aesthetics = "colour") {
  check_ggplot2()
  ggplot2::scale_colour_manual(..., values = side_colours(), aesthetics = aesthetics)
}

#' @rdname scale_colour_side
#' @export
scale_fill_side <- function(..., aesthetics = "fill") {
  scale_colour_side(..., aesthetics = aesthetics)
}

#' Theme with the colours of the board
#'
#' A ggplot2 theme with panels in the colour of the board's dark squares, on
#' which the light and the dark colours of [scale_colour_side()] both stand
#' out, inside the darker background of the same theme of
#' <https://mcanzi.de>. Layers without colours of their own are drawn in the
#' light colour of the pieces. The theme needs ggplot2 4.0.0 or later.
#'
#' @param base_size The size of the text in points.
#' @param theme The colours: `"green"` or `"purple"`, as in
#'   [plot_position()].
#'
#' @return A ggplot2 theme.
#'
#' @inherit scale_colour_side examples
#'
#' @export
theme_rafflesia <- function(base_size = 11, theme = "green") {
  check_ggplot2()
  check_number(base_size, Inf)
  check_theme(theme)
  shown <- palette[[theme]]
  light <- shown[["piece-white"]]
  ink <- ggplot2::element_text(colour = light)
  ggplot2::theme_minimal(base_size = base_size) +
    ggplot2::theme(
      text = ink,
      axis.text = ink,
      strip.text = ggplot2::element_text(colour = light, face = "bold", hjust = 0),
      plot.background = ggplot2::element_rect(fill = shown[["understory"]], colour = NA),
      panel.background = ggplot2::element_rect(fill = shown[["board-dark"]], colour = NA),
      panel.grid.major = ggplot2::element_line(colour = shown[["understory"]], linewidth = 0.3),
      panel.grid.minor = ggplot2::element_blank(),
      geom = ggplot2::element_geom(ink = light, paper = shown[["board-dark"]], accent = shown[["board-arrow"]]),
      legend.position = "top",
      legend.justification = "left"
    )
}
