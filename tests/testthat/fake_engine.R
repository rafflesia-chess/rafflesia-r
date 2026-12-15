input <- file("stdin", "r")
score <- "cp 30"
silent <- FALSE
moves <- 0
say <- function(...) {
  cat(..., "\n", sep = "")
  flush(stdout())
}
repeat {
  line <- readLines(input, n = 1)
  if (length(line) == 0 || line == "quit") {
    break
  }
  words <- strsplit(line, " ")[[1]]
  if (line == "uci") {
    say("id name Fake engine 1.0")
    say("uciok")
  } else if (line == "isready") {
    say("readyok")
  } else if (words[1] == "setoption") {
    value <- sub(".* value ", "", line)
    switch(words[3], Score = score <- value, Pawns = score <- paste0("cp ", value, "00"), Silent = silent <- value == "true")
  } else if (words[1] == "position") {
    moves <- length(words) - match("moves", words, nomatch = length(words))
  } else if (words[1] == "go" && score == "stop") {
    break
  } else if (words[1] == "go" && silent) {
    say("bestmove e2e4")
  } else if (words[1] == "go") {
    say("info string asked ", line)
    say("info depth 1 score cp 1 nodes 1 pv a2a3")
    say("info depth ", moves, " seldepth 9 multipv 1 score ", score, " nodes ", words[length(words)], " nps 100 pv e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1")
    say("info depth 99 score cp 999 lowerbound nodes 9 pv a2a4")
    say("info depth 99 multipv 2 score cp 888 nodes 9 pv h2h4")
    say("bestmove e2e4 ponder e7e5")
  }
}
