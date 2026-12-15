save_internal <- function(...) {
  kept <- new.env()
  if (file.exists("R/sysdata.rda")) load("R/sysdata.rda", envir = kept)
  list2env(list(...), kept)
  save(list = ls(kept), envir = kept, file = "R/sysdata.rda", compress = "xz", version = 3)
}
