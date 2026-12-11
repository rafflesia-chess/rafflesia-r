# Version of the engine

Gives the release of 'Rafflesia' that is part of the package, or the
name and version of another engine. Results can change from one release
to the next, so report it with your analysis.

## Usage

``` r
engine_version(engine = NULL)
```

## Arguments

- engine:

  `NULL` for 'Rafflesia', or another engine from
  [`uci_engine()`](https://rafflesia-chess.github.io/rafflesia-r/reference/uci_engine.md).

## Value

A string, such as `"0.7.0"` for 'Rafflesia' or `"Stockfish 19"` for
another engine.

## Examples

``` r
engine_version()
#> [1] "0.7.0"
```
