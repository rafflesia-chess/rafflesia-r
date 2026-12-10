# https://github.com/lichess-org/chess-openings/tree/48a8c0e733facfdc9a3723fe882e51ec28014074 (CC0)
devtools::load_all()
library(dplyr)
library(purrr)
library(stringr)

commit <- "48a8c0e733facfdc9a3723fe882e51ec28014074"

openings <- c("a", "b", "c", "d", "e") |>
  map(\(volume) {
    str_glue("https://raw.githubusercontent.com/lichess-org/chess-openings/{commit}/{volume}.tsv") |>
      readr::read_tsv(col_types = "ccc")
  }) |>
  list_rbind() |>
  mutate(
    san = str_squish(str_remove_all(pgn, "\\d+\\.+")),
    uci = to_uci(start_fen, san),
    fen = position_after(start_fen, uci)
  ) |>
  select(eco, opening = name, san, uci, fen)

usethis::use_data(openings, overwrite = TRUE, compress = "xz", version = 3)
