release <- "0.4.0"

stringr::str_glue("https://raw.githubusercontent.com/rafflesia-chess/rafflesia/v{release}/rafflesia.js") |>
  download.file("inst/js/rafflesia.js", mode = "wb")
