library(dplyr)
library(purrr)
library(stringr)
library(tibble)
library(tidyr)

curve <- function(from, values) {
  points <- rbind(from, matrix(values, ncol = 2, byrow = TRUE))
  t <- seq(0.05, 1, by = 0.05)
  cbind((1 - t)^3, 3 * t * (1 - t)^2, 3 * t^2 * (1 - t), t^3) %*% points
}

outline <- function(d) {
  str_extract_all(d, "M[^M]+")[[1]] |> map(\(subpath) {
    steps <- str_match_all(subpath, "([MLC])([^MLCZ]+)")[[1]]
    values <- str_split(steps[, 3], " ") |> map(as.numeric)
    points <- reduce2(steps[, 2], values, \(done, letter, value) {
      rbind(done, if (letter == "C") curve(done[nrow(done), ], value) else value)
    }, .init = NULL)
    list(x = points[, 1] / 100, y = 1 - points[, 2] / 100)
  })
}

rim_width <- 0.026

grow <- \(shape, by) polyclip::polyoffset(shape, by, jointype = "round", eps = 1e-6, arctol = 5e-4)

with_rim <- function(shapes, parts) {
  split(seq_along(shapes), cumsum(parts == "body")) |>
    map(\(i) {
      inside <- grow(shapes[[i[1]]], -rim_width / 2)
      marks <- map(shapes[i[-1]], polyclip::polyclip, B = inside, op = "intersection", eps = 1e-6)
      c(list(rim = grow(shapes[[i[1]]], rim_width / 2), body = inside), set_names(marks, parts[i[-1]]))
    }) |>
    unname() |>
    list_flatten()
}

pieces <- xml2::read_xml("data-raw/pieces.svg") |>
  xml2::xml_ns_strip() |>
  xml2::xml_find_all("//g") |>
  map(\(piece) {
    paths <- xml2::xml_find_all(piece, "path")
    drawn <- with_rim(map(xml2::xml_attr(paths, "d"), outline), xml2::xml_attr(paths, "class"))
    tibble(piece = xml2::xml_attr(piece, "id"), part = names(drawn), shape = unname(drawn))
  }) |>
  list_rbind() |>
  unnest_longer(shape) |>
  mutate(layer = row_number(), shape = map(shape, \(s) tibble(x = round(s$x, 4), y = round(s$y, 4)))) |>
  unnest(shape)

save(pieces, file = "R/sysdata.rda", compress = "xz", version = 3)
