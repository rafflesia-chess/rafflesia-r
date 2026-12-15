skip_if_not_installed("ggplot2", ggplot2_version)

test_that("a position is drawn with every piece and arrow", {
  p <- plot_position(start, arrows = c("e2e4", NA, "g1f3"))
  expect_s3_class(p, "ggplot")
  expect_equal(nrow(ggplot2::layer_data(p, 1)), 64)
  expect_equal(dplyr::n_distinct(ggplot2::layer_data(p, 4)$group), 2)
  corner <- dplyr::filter(ggplot2::layer_data(p, 1), x == 1, y == 1)
  expect_equal(corner$fill, board_colours()[["dark"]], ignore_attr = TRUE)
  expect_setequal(p$layers[[2]]$data$square, c(1:16, 49:64))
})

test_that("each arrow is one shape without outline, its tip just short of the centre of the square moved to", {
  tip <- palette_number("board-arrow-tip")
  for (flip in c(FALSE, TRUE)) {
    shape <- ggplot2::layer_data(plot_position(start, arrows = c("e2e3", "g1f3"), flip = flip), 4)
    expect_equal(as.vector(table(shape$group)), c(7, 7))
    expect_equal(sqrt((abs(shape$x[c(4, 11)]) - c(5, 6))^2 + (abs(shape$y[c(4, 11)]) - 3)^2), c(tip, tip))
    expect_equal(abs((shape$x[8] + shape$x[14]) / 2), 7)
    expect_equal(abs(shape$x[3] - shape$x[5]), palette_number("board-arrow-head"))
    expect_equal(unique(shape$fill), board_colours()[["arrow"]], ignore_attr = TRUE)
    expect_equal(unique(shape$alpha), palette_number("board-arrow-alpha"))
    expect_true(all(is.na(shape$colour)))
  }
  expect_equal(nrow(ggplot2::layer_data(plot_position(start, arrows = "e2e2"), 4)), 0)
})

test_that("arrows can be legal moves in SAN", {
  both <- plot_position(start, arrows = c("Nf3", "e2e4"))
  expect_equal(ggplot2::layer_data(both, 4)[c("x", "y")], ggplot2::layer_data(plot_position(start, arrows = c("g1f3", "e2e4")), 4)[c("x", "y")])
  expect_match(ggplot2::get_alt_text(both), "Arrows: Nf3, e2e4.", fixed = TRUE)
})

test_that("the names of the players stand on their sides of the board", {
  for (flip in c(FALSE, TRUE)) {
    p <- plot_position(start, flip = flip, score = 0.5, white = "Gukesh D", black = "Sindarov, Javokhir")
    names_drawn <- ggplot2::layer_data(p, 8)
    expect_equal(names_drawn$label, c("Gukesh D", "Sindarov, Javokhir"))
    expect_equal(abs(names_drawn$y), c(0.5 - bar_gap, 8.5 + bar_gap))
    expect_equal(names_drawn$x, if (flip) c(-8.5, -8.5) else c(0.5, 0.5))
    expect_equal(names_drawn$vjust, if (flip) c(0, 1) else c(1, 0))
  }
  only <- plot_position(start, black = "Sindarov, Javokhir")
  expect_equal(ggplot2::layer_data(only, 6)$label, "Sindarov, Javokhir")
  expect_match(ggplot2::get_alt_text(only), "^A chess position. Black is Sindarov, Javokhir. White:")
  expect_error(plot_position(start, white = NA_character_), "`white` must be one name, given as a string")
  expect_error(plot_position(start, black = c("a", "b")), "`black` must be one name")
})

test_that("the last move is shaded and its mark drawn on the corner of its square", {
  for (flip in c(FALSE, TRUE)) {
    p <- plot_position(after_e4, last = "e2e4", mark = "??", flip = flip)
    shaded <- ggplot2::layer_data(p, 2)
    expect_equal(abs(shaded$x), c(5, 5))
    expect_equal(abs(shaded$y), c(2, 4))
    expect_equal(shaded$xmax - shaded$xmin, c(1, 1))
    expect_equal(unique(shaded$fill), palette$green[["board-last"]])
    glyphs <- ggplot2::layer_data(p, 7)
    expect_equal(abs(unique(glyphs$x)), 5 + palette_number("mark-shift") * if (flip) -1 else 1)
    expect_equal(abs(unique(glyphs$y)), 4 + palette_number("mark-shift") * if (flip) -1 else 1)
    expect_equal(glyphs$label, c("?", "?"))
    expect_equal(glyphs$along, palette_number("mark-blunder-at"))
    expect_equal(unique(glyphs$fill), palette$green[["mark-blunder"]])
    expect_equal(unique(glyphs$colour), palette$green[["mark-ink"]])
  }
  corner <- plot_position("rnbqkbnR/ppppppp1/8/8/8/8/PPPPPPP1/RNBQKBN1 b Qq - 0 1", last = "h7h8", mark = "!")
  edge <- 8.5 - palette_number("mark-ring")
  expect_equal(unique(ggplot2::layer_data(corner, 7)$x), edge - palette_number("mark-width") / 2)
  expect_equal(unique(ggplot2::layer_data(corner, 7)$y), edge - palette_number("mark-height") / 2)
  dubious <- plot_position(after_e4, last = "e2e4", mark = "?!")
  expect_match(
    ggplot2::get_alt_text(dubious), "The last move was e2e4, marked ?! as a questionable move. Black is to move.",
    fixed = TRUE
  )
  unmarked <- plot_position(after_e4, last = "e2e4", mark = NA)
  expect_equal(nrow(ggplot2::layer_data(unmarked, 7)), 0)
  expect_match(ggplot2::get_alt_text(unmarked), "The last move was e2e4. Black", fixed = TRUE)
})

test_that("the badges and their signs grow with the board they are drawn on", {
  p <- plot_position(after_e4, last = "e2e4", mark = "?!")
  drawn_at <- function(mm) {
    grDevices::pdf(NULL)
    on.exit(grDevices::dev.off())
    grid::pushViewport(grid::viewport(width = grid::unit(mm, "mm"), height = grid::unit(mm, "mm")))
    grid::makeContent(ggplot2::layer_grob(p, 7)[[1]])$children
  }
  small <- drawn_at(80)
  large <- drawn_at(160)
  square <- 80 / 8 / 25.4 * 72.27
  expect_length(small, 2)
  expect_equal(small[[2]]$label, c("?", "!"))
  expect_equal(small[[2]]$gp$fontsize, palette_number("mark-size") * square)
  expect_equal(large[[2]]$gp$fontsize, 2 * small[[2]]$gp$fontsize)
  expect_equal(large[[1]]$gp$lwd, 2 * small[[1]]$gp$lwd)
  expect_equal(small[[1]]$gp$fill, palette$green[["mark-inaccuracy"]])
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

test_that("coordinates stand in the edge squares, light on dark squares and dark on light ones", {
  for (flip in c(FALSE, TRUE)) {
    labels <- ggplot2::layer_data(plot_position(start, flip = flip), 3)
    expect_setequal(labels$label, c(1:8, letters[1:8]))
    on <- dplyr::mutate(labels, x = round(abs(x)), y = round(abs(y)))
    expect_equal(unique(on$x[on$label %in% 1:8]), if (flip) 8 else 1)
    expect_equal(unique(on$y[on$label %in% letters]), if (flip) 8 else 1)
    expect_equal(labels$colour, unname(board_colours()[paste0("on_", shade_of(on$x, on$y))]))
  }
})

test_that("the evaluation bar stands right of the board, White's part on White's side", {
  for (flip in c(FALSE, TRUE)) {
    p <- plot_position(start, score = 0.25, flip = flip)
    tiles <- ggplot2::layer_data(p, 1)
    bar <- ggplot2::layer_data(p, 6)
    expect_gt(min(bar$xmin, bar$xmax), max(tiles$xmin, tiles$xmax))
    expect_equal(bar$fill, unname(board_colours()[c("White_body", "Black_body")]))
    expect_equal(sort(abs(c(bar$ymin[1], bar$ymax[1]))), c(0.5, 2.5))
    expect_equal(sort(abs(c(bar$ymin[2], bar$ymax[2]))), c(2.5, 8.5))
  }
  expect_equal(nrow(ggplot2::layer_data(plot_position(start), 5)), 1)
  expect_equal(ggplot2::layer_data(plot_position(start, score = 0.25), 7)$label, "0.25")
  on_dark <- plot_position(start, score = 0.25) + ggplot2::theme(geom = ggplot2::element_geom(ink = "white"))
  expect_equal(ggplot2::layer_data(on_dark, 7)$colour, "white")
  expect_length(plot_position(start)$layers, 5)
  expect_match(ggplot2::get_alt_text(plot_position(start, score = 1)), "Evaluation bar: White's expected score is 1.00.$")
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
  expect_error(plot_position(1), "`fen` must be a character vector")
  expect_identical(ggplot2::layer_data(plot_position(factor(start)), 2), ggplot2::layer_data(plot_position(start), 2))
  expect_error(plot_position("nonsense"), "Not a chess position: nonsense")
  expect_error(plot_position(start, arrows = c("Nf6", "e2e9", "e4 e5")), "Not a move: Nf6, e2e9, e4 e5")
  expect_error(plot_position(start, arrows = ""), "`arrows` must be moves")
  expect_error(plot_position(start, arrows = 1), "`arrows` must be a character vector")
  expect_error(plot_position(start, flip = NA), "`flip` must be")
  expect_error(plot_position(start, score = 1.5), "`score` must be one number from 0 to 1")
  expect_error(plot_position(start, score = NA_real_), "`score` must be one number from 0 to 1")
  expect_error(plot_position(start, mark = "?"), "`mark` needs `last`, the move that it marks")
  expect_error(
    plot_position(start, last = "e2e4", mark = "?!!"), "`mark` must be one of `!!`, `!`, `!?`, `?!`, `?` or `??`, or `NA`.",
    fixed = TRUE
  )
  expect_error(plot_position(start, last = "e7e5"), "`last` must be the move that led to `fen`, such as \"e2e4\", with a black piece")
  expect_error(plot_position(start, last = "e4"), "`last` must be the move that led to `fen`")
})

game <- tibble::tibble(ply = 0:3, score = c(0.5, 0.7, NA, 1), game = 1)
over_game <- ggplot2::ggplot(game, ggplot2::aes(ply, score))

test_that("the evaluation fills White's share and Black's, with the even line on top", {
  p <- over_game + geom_eval()
  expect_warning(drawn <- ggplot2::layer_data(p), "Removed 1 row")
  game <- dplyr::filter(game, !is.na(score))
  expect_equal(nrow(drawn), 9)
  white <- dplyr::filter(drawn, fill == side_colours()[["White"]])
  black <- dplyr::filter(drawn, fill == side_colours()[["Black"]])
  even <- dplyr::filter(drawn, is.na(fill))
  expect_equal(white$ymax, game$score)
  expect_equal(black$ymin, game$score)
  expect_equal(c(unique(white$ymin), unique(black$ymax), unique(even$ymin), unique(even$ymax)), c(0, 1, 0.5, 0.5))
  expect_lt(max(white$group), min(black$group))
  expect_lt(max(black$group), min(even$group))
})

test_that("evaluations in place of expected scores are refused", {
  p <- ggplot2::ggplot(tibble::tibble(ply = 0:2, cp = c(20, -30, 10)), ggplot2::aes(ply, cp)) + geom_eval()
  expect_warning(drawn <- ggplot2::layer_data(p), "`y` must be White's expected score, from 0 to 1")
  expect_equal(nrow(drawn), 0)
})

test_that("each game keeps its own bands", {
  two <- dplyr::bind_rows(game, dplyr::mutate(game, game = 2))
  p <- ggplot2::ggplot(two, ggplot2::aes(ply, score, group = game)) + geom_eval(na.rm = TRUE)
  expect_length(unique(ggplot2::layer_data(p)$group), 6)
  expect_no_warning(ggplot2::ggplotGrob(p))
})

test_that("the evaluation axis runs from mate to mate, labelled in pawns", {
  p <- over_game + geom_eval(na.rm = TRUE) + scale_y_eval()
  axis <- ggplot2::layer_scales(p)$y
  expect_equal(axis$get_limits(), c(0, 1))
  expect_equal(axis$get_labels(), c("-5", "-2", "0", "+2", "+5"))
  expect_equal(axis$get_breaks(), expected_score(c(-500, -200, 0, 200, 500)))
  expect_equal(axis$name, "Evaluation")
})

test_that("sides and results take the colours of the pieces", {
  results <- tibble::tibble(result = factor(c("1-0", "0-1", "1/2-1/2", "1-0"), c("1-0", "1/2-1/2", "0-1")))
  p <- ggplot2::ggplot(results, ggplot2::aes(result, fill = result)) + ggplot2::geom_bar() + scale_fill_side()
  expect_equal(ggplot2::layer_data(p)$fill, unname(side_colours()[c("1-0", "1/2-1/2", "0-1")]))
  sides <- tibble::tibble(x = 1:3, side = c("White", "Black", "other"))
  p <- ggplot2::ggplot(sides, ggplot2::aes(x, x, colour = side)) + ggplot2::geom_point() + scale_colour_side()
  expect_equal(ggplot2::layer_data(p)$colour, c(side_colours()[["White"]], side_colours()[["Black"]], "grey50"))
  expect_equal(scale_fill_side(name = "Side")$aesthetics, "fill")
})

test_that("the theme has the colours of the board and checks its size", {
  look <- theme_rafflesia(14)
  expect_s3_class(look, "theme")
  expect_equal(look$panel.background$fill, palette$green[["board-dark"]], ignore_attr = TRUE)
  expect_equal(look$plot.background$fill, palette$green[["understory"]], ignore_attr = TRUE)
  expect_equal(look$geom$ink, palette$green[["piece-white"]], ignore_attr = TRUE)
  expect_equal(look$text$size, 14)
  purple <- theme_rafflesia(theme = "purple")
  expect_equal(purple$panel.background$fill, palette$purple[["board-dark"]], ignore_attr = TRUE)
  expect_equal(purple$geom$accent, palette$purple[["board-arrow"]], ignore_attr = TRUE)
  expect_error(theme_rafflesia(0), "`base_size` must be one number of at least 1")
  expect_error(theme_rafflesia(theme = "red"), "`theme` must be `green` or `purple`.", fixed = TRUE)
})

test_that("the purple board changes the squares and the arrow, not the last move or the marks", {
  drawn <- purrr::map(c("green", "purple"), \(theme) plot_position(after_e4, arrows = "e7e5", last = "e2e4", mark = "?", theme = theme))
  for (i in 1:2) {
    theme <- c("green", "purple")[i]
    tiles <- ggplot2::layer_data(drawn[[i]], 1)
    expect_setequal(unique(tiles$fill), unname(palette[[theme]][c("board-light", "board-dark")]))
    expect_equal(unique(ggplot2::layer_data(drawn[[i]], 5)$fill), palette[[theme]][["board-arrow"]], ignore_attr = TRUE)
  }
  expect_equal(ggplot2::layer_data(drawn[[1]], 2)$fill, ggplot2::layer_data(drawn[[2]], 2)$fill)
  expect_equal(ggplot2::layer_data(drawn[[1]], 7)$fill, ggplot2::layer_data(drawn[[2]], 7)$fill)
  expect_error(plot_position(start, theme = c("green", "purple")), "`theme` must be `green` or `purple`.", fixed = TRUE)
})

test_that("the colours and sizes of the board are those mcanzi.de publishes", {
  skip_on_cran()
  skip_if_offline("mcanzi.de")
  expect_equal(palette_of(suppressWarnings(readLines(palette_address))), palette)
})
