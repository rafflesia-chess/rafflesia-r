skip_if_not_installed("ggplot2", "3.5.0")

test_that("a position is drawn with every piece and arrow", {
  p <- plot_position(start, arrows = c("e2e4", NA, "g1f3"))
  expect_s3_class(p, "ggplot")
  expect_equal(nrow(ggplot2::layer_data(p, 1)), 64)
  expect_equal(nrow(ggplot2::layer_data(p, 4)), 2)
  expect_equal(nrow(ggplot2::layer_data(p, 5)), 2)
  corner <- dplyr::filter(ggplot2::layer_data(p, 1), x == 1, y == 1)
  expect_equal(corner$fill, board_colours[["dark"]], ignore_attr = TRUE)
  expect_setequal(p$layers[[2]]$data$square, c(1:16, 49:64))
})

test_that("the alt text tells what is shown", {
  expect_equal(
    ggplot2::get_alt_text(plot_position(checkmated, arrows = "g8f8")),
    paste(
      "A chess position. White: king e1, rook a8. Black: king g8, pawn f7, pawn g7, pawn h7.",
      "Black is to move. Arrows: g8f8."
    )
  )
})

test_that("coordinates stand in the edge squares, in the colour of the other squares", {
  for (flip in c(FALSE, TRUE)) {
    labels <- ggplot2::layer_data(plot_position(start, flip = flip), 3)
    expect_setequal(labels$label, c(1:8, letters[1:8]))
    on <- dplyr::mutate(labels, x = round(abs(x)), y = round(abs(y)))
    expect_equal(unique(on$x[on$label %in% 1:8]), if (flip) 8 else 1)
    expect_equal(unique(on$y[on$label %in% letters]), if (flip) 8 else 1)
    expect_false(any(labels$colour == board_colours[shade_of(on$x, on$y)]))
  }
})

test_that("the board can be turned", {
  p <- plot_position(mate_in_1, flip = TRUE)
  tiles <- ggplot2::layer_data(p, 1)
  expect_equal(range(tiles$x), c(-8, -1))
  expect_no_error(ggplot2::ggplotGrob(p))
})

test_that("every piece has a rim around it and no line of a fixed width", {
  drawn <- ggplot2::layer_data(plot_position(start), 2)
  expect_false(is.unsorted(drawn$group))
  expect_false(anyNA(drawn$fill))
  expect_true(all(is.na(drawn$colour)))
  expect_setequal(pieces$piece, names(piece_names))
  size <- pieces |>
    dplyr::filter(part %in% c("rim", "body")) |>
    dplyr::summarise(low = min(y), .by = c(piece, part))
  gap <- size$low[size$part == "body"] - size$low[size$part == "rim"]
  expect_equal(gap, rep(0.026, 6), tolerance = 0.01)
})

test_that("pieces stay inside their squares, in the same place seen from both sides", {
  reach <- \(flip) {
    ggplot2::layer_data(plot_position(start, flip = flip), 2) |>
      dplyr::mutate(x = abs(x) - round(abs(x)), y = abs(y) - round(abs(y)))
  }
  white <- reach(FALSE)
  expect_lt(max(abs(c(white$x, white$y))), 0.5)
  expect_equal(range(reach(TRUE)$y), -rev(range(white$y)))
})

test_that("wrong arguments give plain errors", {
  expect_error(plot_position(c(start, start)), "`fen` must be one position")
  expect_error(plot_position(NA_character_), "`fen` must be one position")
  expect_error(plot_position("nonsense"), "Not a chess position: nonsense")
  expect_error(plot_position(start, arrows = "Nf3"), "Not a move: Nf3")
  expect_error(plot_position(start, arrows = 1), "`arrows` must be a character vector")
  expect_error(plot_position(start, flip = NA), "`flip` must be")
})
