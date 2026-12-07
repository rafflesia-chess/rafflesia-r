devtools::load_all()

fen <- "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3"
best <- analyse_positions(fen)
ggplot2::ggsave("man/figures/position.png", plot_position(fen, arrows = best$move), width = 5, height = 5, dpi = 160, bg = "white")
