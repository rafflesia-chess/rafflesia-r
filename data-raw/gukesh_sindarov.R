devtools::load_all()
library(dplyr)

# https://lichess.org/study/iCORwmvf/qXXz1DIr
study <- withr::local_tempfile(fileext = ".pgn")
download.file("https://lichess.org/api/study/iCORwmvf/qXXz1DIr.pgn?comments=false&variations=false", study, quiet = TRUE)
read_pgn(study) |>
  select(!c(white_fide_id, black_fide_id, annotator, orientation, variant, study_name, chapter_name, chapter_url)) |>
  filter(ply <= max(ply[!is.na(clock)]) + 1) |>
  mutate(played = if_else(ply == max(ply), NA, played)) |>
  write_pgn("inst/extdata/gukesh_sindarov.pgn")
