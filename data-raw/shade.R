library(purrr)
library(stringr)

source("data-raw/paths.R")

shading <- list(
  p = list(close = 4, depth = 6.5),
  n = list(close = 4, depth = 6.5),
  b = list(close = 4, depth = 6.5),
  r = list(close = 6, depth = 6.5),
  q = list(close = c(14, rep(0, 5)), depth = c(6.5, rep(4.5, 5))),
  k = list(close = c(0, 4), depth = c(5, 6.5))
)

area <- \(p) abs(sum(p$x * c(p$y[-1], p$y[1]) - c(p$x[-1], p$x[1]) * p$y)) / 2

rim <- function(shape, close, depth) {
  closed <- if (close > 0) grow(grow(shape, close, 0.01), -close, 0.01) else shape
  away <- map(closed, \(p) list(x = p$x - depth, y = p$y))
  polyclip::polyclip(shape, polyclip::polyclip(closed, away, op = "minus"), op = "intersection") |>
    keep(\(p) area(p) > 0.3)
}

size <- \(v) sqrt(sum(v^2))
sizes <- \(m) sqrt(rowSums(m^2))
unit <- \(v) v / size(v)
distance <- \(a, b) size(a - b)

bezier <- function(b, t) {
  outer((1 - t)^3, b[1, ]) + outer(3 * t * (1 - t)^2, b[2, ]) + outer(3 * t^2 * (1 - t), b[3, ]) + outer(t^3, b[4, ])
}

tangent <- function(b, t) {
  3 * (outer((1 - t)^2, b[2, ] - b[1, ]) + outer(2 * (1 - t) * t, b[3, ] - b[2, ]) + outer(t^2, b[4, ] - b[3, ]))
}

bend <- \(b, t) 6 * (outer(1 - t, b[3, ] - 2 * b[2, ] + b[1, ]) + outer(t, b[4, ] - 2 * b[3, ] + b[2, ]))

chord <- function(pts) {
  u <- c(0, cumsum(sizes(diff(pts))))
  u / u[length(u)]
}

least_squares <- function(pts, u, t1, t2) {
  first <- pts[1, ]
  last <- pts[nrow(pts), ]
  s <- 1 - u
  a1 <- outer(3 * u * s^2, t1)
  a2 <- outer(3 * u^2 * s, t2)
  rest <- pts - outer(s^3 + 3 * u * s^2, first) - outer(3 * u^2 * s + u^3, last)
  c11 <- sum(a1 * a1)
  c12 <- sum(a1 * a2)
  c22 <- sum(a2 * a2)
  det <- c11 * c22 - c12^2
  span <- distance(last, first)
  left <- if (det != 0) (sum(a1 * rest) * c22 - c12 * sum(a2 * rest)) / det else 0
  right <- if (det != 0) (c11 * sum(a2 * rest) - c12 * sum(a1 * rest)) / det else 0
  if (left < 1e-6 * span || right < 1e-6 * span) left <- right <- span / 3
  rbind(first, first + t1 * left, last + t2 * right, last)
}

worst <- function(pts, b, u) {
  inner <- 2:(nrow(pts) - 1)
  error <- sizes(bezier(b, u[inner]) - pts[inner, , drop = FALSE])
  list(error = max(error), at = inner[which.max(error)])
}

newton <- function(pts, u, b) {
  off <- bezier(b, u) - pts
  slope <- tangent(b, u)
  den <- rowSums(slope^2) + rowSums(off * bend(b, u))
  ifelse(den != 0, pmin(1, pmax(0, u - rowSums(off * slope) / den)), u)
}

fit <- function(pts, t1, t2, tol) {
  n <- nrow(pts)
  if (n < 3) {
    reach <- distance(pts[n, ], pts[1, ]) / 3
    return(list(rbind(pts[1, ], pts[1, ] + t1 * reach, pts[n, ] + t2 * reach, pts[n, ])))
  }
  u <- chord(pts)
  b <- least_squares(pts, u, t1, t2)
  miss <- worst(pts, b, u)
  for (k in 1:20) {
    if (miss$error <= tol || miss$error >= tol * 6) break
    u <- newton(pts, u, b)
    b <- least_squares(pts, u, t1, t2)
    miss <- worst(pts, b, u)
  }
  if (miss$error <= tol) return(list(b))
  middle <- unit(pts[miss$at - 1, ] - pts[miss$at + 1, ])
  c(fit(pts[1:miss$at, , drop = FALSE], t1, middle, tol), fit(pts[miss$at:n, , drop = FALSE], -middle, t2, tol))
}

resample <- function(pts, step) {
  steps <- map(2:nrow(pts), \(i) {
    n <- max(1, floor(distance(pts[i, ], pts[i - 1, ]) / step + 0.5))
    outer((1:n) / n, pts[i, ] - pts[i - 1, ]) + matrix(pts[i - 1, ], n, 2, byrow = TRUE)
  })
  do.call(rbind, c(list(pts[1, , drop = FALSE]), steps))
}

along <- function(pts, i, direction, reach) {
  j <- i
  walked <- 0
  repeat {
    k <- (j - 1 + direction) %% nrow(pts) + 1
    walked <- walked + distance(pts[k, ], pts[j, ])
    j <- k
    if (walked >= reach || j == i) break
  }
  pts[j, ]
}

corners <- function(pts, angle = 32, reach = 0.7) {
  n <- nrow(pts)
  turn <- map_dbl(seq_len(n), \(i) {
    cosine <- sum(unit(pts[i, ] - along(pts, i, -1, reach)) * unit(along(pts, i, 1, reach) - pts[i, ]))
    acos(max(-1, min(1, cosine))) * 180 / pi
  })
  keep(seq_len(n), \(i) {
    near <- sizes(sweep(pts, 2, pts[i, ])) <= reach
    turn[i] > angle && all(!near | turn < turn[i] | (turn == turn[i] & seq_len(n) >= i))
  })
}

smooth_path <- function(p, tol = 0.06) {
  pts <- cbind(p$x, p$y)
  pts <- pts[c(TRUE, sizes(diff(pts)) > 1e-4), , drop = FALSE]
  if (distance(pts[1, ], pts[nrow(pts), ]) < 1e-4) pts <- pts[-nrow(pts), , drop = FALSE]
  n <- nrow(pts)
  ends <- corners(pts)
  if (!length(ends)) ends <- 1
  curves <- map2(ends, c(ends[-1], ends[1]), \(from, to) {
    run <- resample(pts[if (to > from) from:to else c(from:n, seq_len(to)), , drop = FALSE], 0.25)
    m <- nrow(run)
    fit(run, unit(along(run, 1, 1, 0.5) - run[1, ]), unit(run[m - min(2, m - 2), ] - run[m, ]), tol)
  }) |>
    list_flatten()
  number <- \(v) as.character(round(v, 2))
  paste0(
    "M", paste(number(curves[[1]][1, ]), collapse = " "),
    paste0("C", map_chr(curves, \(b) paste(number(t(b[2:4, ])), collapse = " ")), collapse = ""), "Z"
  )
}

svg <- paste(readLines("data-raw/pieces.svg"), collapse = "\n")
shades <- str_match_all(svg, '<g id="(\\w)"[^>]*>(.*?)</g>')[[1]] |>
  (\(groups) map2(groups[, 2], groups[, 3], \(id, drawn) {
    bodies <- str_match_all(drawn, '<path class="body" d="([^"]*)"/>')[[1]][, 2]
    pmap_chr(list(bodies, shading[[id]]$close, shading[[id]]$depth), \(d, close, depth) {
      rim(path_points(d, 0.01), close, depth) |> map_chr(smooth_path) |> paste(collapse = "")
    })
  }))() |>
  unlist()
found <- gregexpr('<path class="shade" d="[^"]*"/>', svg)
regmatches(svg, found) <- list(sprintf('<path class="shade" d="%s"/>', shades))
writeLines(svg, "data-raw/pieces.svg")
