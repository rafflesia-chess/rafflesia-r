release <- "0.7.0"

stringr::str_glue("https://github.com/rafflesia-chess/rafflesia/releases/download/v{release}/rafflesia.js") |>
  download.file("inst/js/rafflesia.js", mode = "wb")
