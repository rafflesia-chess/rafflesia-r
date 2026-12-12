# Another chess engine

Describes a chess engine that speaks the Universal Chess Interface
(UCI), such as 'Stockfish', so that
[`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md)
can use it in place of 'Rafflesia'. The engine has to be installed on
the computer, where it runs without a connection to the internet.
Running it needs the package processx.

## Usage

``` r
uci_engine(command, args = character(), options = list())
```

## Arguments

- command:

  The path to the engine's program, or its name when the program is on
  the search path, such as `"stockfish"`.

- args:

  Arguments for the program, as a character vector.

- options:

  Options of the engine as a named list, such as `list(Hash = 64)`. Each
  is set when the engine starts.

## Value

A list of class `rafflesia_engine` with the command, the arguments and
the options, for the argument `engine` of
[`analyse_positions()`](https://rafflesia-chess.github.io/rafflesia-r/reference/analyse_positions.md)
and
[`engine_version()`](https://rafflesia-chess.github.io/rafflesia-r/reference/engine_version.md).

## Examples

``` r
if (FALSE) { # nzchar(Sys.which("stockfish")) && rlang::is_installed("processx")
stockfish <- uci_engine("stockfish", options = list(Hash = 32))
engine_version(stockfish)
analyse_positions("6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1", depth = 12, engine = stockfish)
}
```
