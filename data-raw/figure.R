devtools::load_all()
library(dplyr)

on_site <- ggplot2::theme(plot.background = ggplot2::element_blank(), geom = ggplot2::element_geom(ink = palette$green[["piece-white"]]))
save_figure <- function(plot, name, ...) {
  ggplot2::ggsave(file.path("man/figures", name), plot + on_site, dpi = 160, bg = "transparent", ...)
}

fen <- "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3"
best <- analyse_positions(fen)
save_figure(plot_position(fen, arrows = best$move, score = expected_score(best$cp, best$mate, fen)), "position.png", width = 5, height = 5)

readme <- readLines("README.md")
readme_code <- function(heading) {
  opening <- which(readme == "```r" & seq_along(readme) > which(readme == heading))[1]
  closing <- which(readme == "```" & seq_along(readme) > opening)[1]
  parse(text = readme[(opening + 1):(closing - 1)])
}

games <- eval(readme_code("## Draw games"))
save_figure(
  games + theme_rafflesia() + ggplot2::theme(
    panel.background = ggplot2::element_blank(),
    panel.border = ggplot2::element_rect(colour = palette$green[["board-dark"]], fill = NA, linewidth = 0.5)
  ),
  "games.png", width = 7, height = 4.5
)

animate_game <- function(...) rafflesia::animate_game(..., background = palette$green[["floor"]])
withr::with_dir("man/figures", eval(readme_code("## Animate a game")))
