curve <- function(from, values, step) {
  points <- rbind(from, matrix(values, ncol = 2, byrow = TRUE))
  t <- seq(step, 1, by = step)
  cbind((1 - t)^3, 3 * t * (1 - t)^2, 3 * t^2 * (1 - t), t^3) %*% points
}

path_points <- function(d, step = 0.05) {
  str_extract_all(d, "M[^M]+")[[1]] |> map(\(subpath) {
    steps <- str_match_all(subpath, "([MLC])([^MLCZ]+)")[[1]]
    values <- str_split(steps[, 3], " ") |> map(as.numeric)
    points <- reduce2(steps[, 2], values, \(done, letter, value) {
      rbind(done, if (letter == "C") curve(done[nrow(done), ], value, step) else value)
    }, .init = NULL)
    list(x = points[, 1], y = points[, 2])
  })
}

grow <- \(shape, by, arctol = 5e-4) polyclip::polyoffset(shape, by, jointype = "round", eps = 1e-6, arctol = arctol)
