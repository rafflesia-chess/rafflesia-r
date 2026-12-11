## Test environments

- macOS 27 (aarch64), R 4.6.2, local

## R CMD check results

0 errors | 0 warnings | 1 note

- This is a new submission.

## The chess engine in inst/js

`inst/js/rafflesia.js` is the chess engine Rafflesia, which the maintainer wrote in JavaScript and released under the
MIT licence at <https://github.com/rafflesia-chess/rafflesia>. The file is its source code, not minified, and runs inside
R through the package V8. The long string on its fourth line holds the weights of the engine's neural network as text,
which the engine reads as data. `inst/js/bridge.js` belongs to this package and connects the engine to R.
