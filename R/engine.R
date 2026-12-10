engine_env <- new.env(parent = emptyenv())

ask_engine <- function(order, ...) {
  if (is.null(engine_env$context)) {
    context <- V8::v8()
    purrr::walk(
      c("rafflesia.js", "bridge.js"),
      \(file) context$source(system.file("js", file, package = "rafflesia", mustWork = TRUE))
    )
    engine_env$context <- context
  }
  engine_env$context$call(paste0("bridge.", order), ...)
}

#' Version of the engine
#'
#' Gives the release of 'Rafflesia' that is part of the package. Results can
#' change from one release to the next, so report it with your analysis.
#'
#' @return A string, such as `"0.5.2"`.
#'
#' @examples
#' engine_version()
#'
#' @export
engine_version <- function() {
  ask_engine("version")
}
