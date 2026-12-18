# Theme with the colours of the board

A ggplot2 theme with panels in the colour of the board's dark squares,
on which the light and the dark colours of
[`scale_colour_side()`](https://rafflesia-chess.github.io/rafflesia-r/reference/scale_colour_side.md)
both stand out, inside the darker background of the same theme of
<https://mcanzi.de>. Layers without colours of their own are drawn in
the light colour of the pieces. The theme needs ggplot2 4.0.0 or later.

## Usage

``` r
theme_rafflesia(base_size = 11)
```

## Arguments

- base_size:

  The size of the text in points.

## Value

A ggplot2 theme.

## Examples

``` r
library(ggplot2)

rafflesia_games |>
  dplyr::distinct(game, depth_white, result) |>
  ggplot(aes(factor(depth_white), fill = result)) +
  geom_bar() +
  scale_fill_side() +
  labs(x = "Depth of White's search", y = "Games", fill = "Result") +
  theme_rafflesia()
```
