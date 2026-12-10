release <- "0.5.2"

stringr::str_glue("https://raw.githubusercontent.com/rafflesia-chess/rafflesia/v{release}/rafflesia.js") |>
  download.file("inst/js/rafflesia.js", mode = "wb")
