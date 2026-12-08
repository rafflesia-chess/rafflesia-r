#' @details
#' [analyse_positions()] searches positions for the best move and
#' [evaluate_positions()] judges them without search. [expected_score()]
#' turns evaluations into White's expected score. [plot_position()] draws a
#' position, and [geom_eval()], [scale_y_eval()], [scale_colour_side()] and
#' [theme_rafflesia()] draw games with ggplot2. [rafflesia_games] has
#' positions to try them on, and [engine_version()] names the release of the
#' engine.
#'
#' The engine is started when it is first needed and runs on one processor
#' core. It is the file `js/rafflesia.js` of the package, an unchanged copy
#' of a release on <https://github.com/rafflesia-chess/rafflesia>.
#'
#' @importFrom rlang %||%
#' @keywords internal
"_PACKAGE"

utils::globalVariables(c(
  "across", "colour", "fill", "group", "hjust", "label", "layer", "letter", "part", "piece", "pieces", "shape", "side",
  "square", "up", "vjust", "x", "x_end", "x_shape", "xmax", "xmin", "y", "y_end", "y_shape", "ymax", "ymin"
))
