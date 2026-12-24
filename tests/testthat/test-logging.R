json_fields <- function(report) {
  joinspy:::.to_json(joinspy:::.report_to_list(report, timestamp = FALSE))
}

test_that("JSON field types do not depend on the number of keys or issues", {
  x <- data.frame(id = c("a", "b"), k = c("p", "q"))
  y <- data.frame(cid = c("a", "b"), k = c("p", "q"))

  one <- json_fields(join_spy(x, y, by = "k"))
  expect_match(one, '"by": {\n  "x": ["k"],\n  "y": ["k"]\n}', fixed = TRUE)
  expect_match(one, '"issue_types": []', fixed = TRUE)

  named <- json_fields(join_spy(x, y, by = c(id = "cid")))
  expect_match(named, '"by": {\n  "x": ["id"],\n  "y": ["cid"]\n}', fixed = TRUE)

  two <- json_fields(join_spy(x, y, by = c(id = "cid", "k")))
  expect_match(two, '"by": {\n  "x": ["id", "k"],\n  "y": ["cid", "k"]\n}', fixed = TRUE)

  x$k <- c("p ", "q")
  one_issue <- join_spy(x, y, by = "k")
  expect_length(unique(vapply(one_issue$issues, `[[`, "", "type")), 1)
  expect_match(json_fields(one_issue), '"issue_types": ["whitespace"]', fixed = TRUE)
})

test_that(".to_json writes vectors as arrays and missing values as null", {
  to_json <- joinspy:::.to_json
  expect_equal(to_json(list(a = I("x"))), '{\n  "a": ["x"]\n}')
  expect_equal(to_json(list(a = "x")), '{\n  "a": "x"\n}')
  expect_equal(to_json(list(a = c(TRUE, NA, FALSE))), '{\n  "a": [true, null, false]\n}')
  expect_equal(to_json(list(a = c("x", NA))), '{\n  "a": ["x", null]\n}')
})

test_that("JSON strings escape every control character", {
  expect_equal(joinspy:::.json_escape("a\001\b\n\"\\"), "a\\u0001\\u0008\\n\\\"\\\\")
})

test_that("text log names both columns of a renamed key", {
  report <- join_spy(data.frame(id = 1:2), data.frame(cid = 1:2), by = c(id = "cid"))
  text <- joinspy:::.report_to_text(report, timestamp = FALSE)
  expect_match(text, "Join Key: id = cid", fixed = TRUE)
})
