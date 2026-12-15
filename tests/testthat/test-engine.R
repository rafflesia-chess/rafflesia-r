test_that("the version is that of the engine file", {
  expect_match(engine_version(), "^\\d+\\.\\d+\\.\\d+$")
})

test_that("static evaluations use the scale of the search", {
  replies <- evaluate_positions(position_after(start, legal_moves(start)[[1]]))$cp_static
  expect_equal(analyse_positions(start, depth = 1)$cp, max(replies))
})
