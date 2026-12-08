devtools::load_all()

fen <- "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3"
best <- analyse_positions(fen)
board <- plot_position(fen, arrows = best$move, score = expected_score(best$cp, best$mate, fen))
ggplot2::ggsave("man/figures/position.png", board, width = 5, height = 5, dpi = 160, bg = "white")

games <- rafflesia_games |>
  dplyr::filter(game <= 4) |>
  dplyr::mutate(analyse_positions(fen, depth = 6)) |>
  ggplot2::ggplot(ggplot2::aes(ply, expected_score(cp, mate, fen))) +
  geom_eval() +
  scale_y_eval() +
  ggplot2::facet_wrap(ggplot2::vars(game)) +
  ggplot2::labs(x = "Half move") +
  theme_rafflesia()
ggplot2::ggsave("man/figures/games.png", games, width = 7, height = 4.5, dpi = 160)
