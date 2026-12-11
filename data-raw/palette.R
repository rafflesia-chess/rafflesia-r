devtools::load_all()

source("data-raw/internal.R")

local <- "../mcanzi.github.io/themes/arang/assets/css/palette.css"
palette <- palette_of(readLines(if (file.exists(local)) local else palette_address, warn = FALSE))
stopifnot(c("board-light", "board-dark", "board-arrow", "mark-blunder-at") %in% names(palette$green), !identical(palette$green, palette$purple))

save_internal(palette = palette)
