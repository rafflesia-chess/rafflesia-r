release <- "0.6.0"

stringr::str_glue("https://github.com/rafflesia-chess/rafflesia/releases/download/v{release}/rafflesia-net.js") |>
  download.file("inst/js/rafflesia-net.js", mode = "wb")
