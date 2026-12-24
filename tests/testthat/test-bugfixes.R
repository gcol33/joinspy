# =============================================================================
# Regression tests for fixed bugs
# =============================================================================

test_that("log_report records duplicate key counts in text output (#1)", {
  x <- data.frame(id = c(1, 2, 2, 3), val = 1:4)
  y <- data.frame(id = c(1, 2, 3), name = c("a", "b", "c"))
  report <- join_spy(x, y, by = "id")
  expect_equal(report$x_summary$n_duplicates, 1)

  tmp <- tempfile(fileext = ".txt")
  on.exit(unlink(tmp), add = TRUE)
  log_report(report, tmp, timestamp = FALSE)

  content <- paste(readLines(tmp), collapse = "\n")
  expect_match(content, "Duplicated keys: 1")
})

test_that("log_report records duplicate key counts in JSON output (#1)", {
  x <- data.frame(id = c(1, 2, 2, 3), val = 1:4)
  y <- data.frame(id = c(1, 2, 3), name = c("a", "b", "c"))
  report <- join_spy(x, y, by = "id")

  tmp <- tempfile(fileext = ".json")
  on.exit(unlink(tmp), add = TRUE)
  log_report(report, tmp)

  content <- paste(readLines(tmp), collapse = "\n")
  expect_match(content, '"n_duplicates": 1')
})

test_that("composite keys are NA when any component is NA (#3)", {
  x <- data.frame(
    k1 = c("a", "a", "b"),
    k2 = c("x", "y", NA),
    val = 1:3,
    stringsAsFactors = FALSE
  )
  s <- joinspy:::.summarize_keys(x, c("k1", "k2"))
  expect_equal(s$n_na, 1)
})

test_that("composite key NA rows do not match across tables (#3)", {
  x <- data.frame(k1 = c("a", "b"), k2 = c("x", NA), stringsAsFactors = FALSE)
  y <- data.frame(k1 = c("a", "b"), k2 = c("x", NA),
                  name = c("A", "B"), stringsAsFactors = FALSE)
  # Only (a, x) matches; the (b, NA) rows must not match each other
  pred <- joinspy:::.predict_row_counts(x, y, c("k1", "k2"))
  expect_equal(pred$inner, 1)
})

test_that("predicted row counts stay numeric, not coerced to integer (#4)", {
  x <- data.frame(id = c(1, 1, 2), val = 1:3)
  y <- data.frame(id = c(1, 2), name = c("a", "b"))
  pred <- joinspy:::.predict_row_counts(x, y, "id")
  expect_type(pred$inner, "double")
  expect_type(pred$full, "double")
})

test_that("printing a report with brace-containing column names is safe (#5)", {
  x <- data.frame(`a{b}` = c("1 ", "2"), check.names = FALSE,
                  stringsAsFactors = FALSE)
  y <- data.frame(`a{b}` = c("1", "3"), check.names = FALSE,
                  stringsAsFactors = FALSE)
  report <- join_spy(x, y, by = "a{b}")
  expect_no_error(capture.output(print(report)))
})

test_that("suggest_repairs produces valid code for non-syntactic names (#6)", {
  x <- data.frame(`order id` = c("A ", "B"), check.names = FALSE,
                  stringsAsFactors = FALSE)
  y <- data.frame(`order id` = c("A", "B"), check.names = FALSE,
                  stringsAsFactors = FALSE)
  report <- join_spy(x, y, by = "order id")
  sugg <- suppressMessages(suggest_repairs(report))

  expect_true(any(grepl('[["order id"]]', sugg, fixed = TRUE)))
  for (s in sugg) {
    expect_silent(parse(text = s))
  }
})

test_that("package works without base R %||% (import is present) (#2)", {
  # %||% must resolve from the package namespace, not depend on base R >= 4.4
  expect_true(exists("%||%", envir = asNamespace("joinspy")))
})

test_that("empty-string keys get a predicted row count", {
  x <- data.frame(id = c("", "", "a"), v = 1:3, stringsAsFactors = FALSE)
  y <- data.frame(id = c("", "a", "b"), w = 1:3, stringsAsFactors = FALSE)
  pred <- joinspy:::.predict_row_counts(x, y, "id")
  expect_equal(pred$inner, nrow(merge(x, y, by = "id")))
  expect_equal(pred$left, nrow(merge(x, y, by = "id", all.x = TRUE)))
  expect_equal(pred$full, nrow(merge(x, y, by = "id", all = TRUE)))

  res <- suppressMessages(check_cartesian(x, y, by = "id"))
  expect_equal(res$total_inner, 3)
  expect_equal(res$worst_keys$product[res$worst_keys$key == ""], 2)
})

test_that("key_duplicates counts keys by value, not by table position", {
  num <- key_duplicates(data.frame(id = c(10, 10, 20, 30, 30, 30), v = 1:6), "id")
  expect_equal(num$.n_duplicates, c(2L, 2L, 3L, 3L, 3L))

  chr <- key_duplicates(
    data.frame(id = c("b", "b", "", ""), v = 1:4, stringsAsFactors = FALSE),
    "id"
  )
  expect_equal(chr$.n_duplicates, c(2L, 2L, 2L, 2L))

  fct <- key_duplicates(
    data.frame(id = factor(c("a", "a", "b", "c", "c", "c"), levels = c("c", "b", "a"))),
    "id"
  )
  expect_equal(fct$.n_duplicates, c(2L, 2L, 3L, 3L, 3L))
})

test_that("a partially named by uses the value for unnamed elements", {
  expect_equal(
    joinspy:::.resolve_by(c("a", b = "c")),
    list(x = c("a", "b"), y = c("a", "c"))
  )
  x <- data.frame(a = 1:2, b = 1:2)
  y <- data.frame(a = 1:2, c = 1:2, w = 3:4)
  report <- join_spy(x, y, by = c("a", b = "c"))
  expect_equal(report$expected_rows$inner, 2)
  expect_match(
    paste(cli::ansi_strip(capture.output(print(report), type = "message")), collapse = "\n"),
    "Join columns: a, b = c", fixed = TRUE
  )
  res <- join_strict(x, y, by = c("a", b = "c"), expect = "1:1")
  expect_equal(nrow(res), 2)
})

test_that("detect_cardinality errors on a missing key column", {
  x <- data.frame(id = c(1, 1, 2))
  y <- data.frame(id = 1:2)
  expect_error(detect_cardinality(x, y, "nope"), "not found")
})

test_that("JSON log writes null for an undefined match rate", {
  report <- join_spy(
    data.frame(id = character(0), stringsAsFactors = FALSE),
    data.frame(id = "a", stringsAsFactors = FALSE),
    by = "id"
  )
  json <- joinspy:::.to_json(joinspy:::.report_to_list(report, timestamp = FALSE))
  expect_match(json, '"match_rate": null', fixed = TRUE)
  expect_false(grepl(": NA", json, fixed = TRUE))
  expect_equal(joinspy:::.to_json(list(a = c(1, NA, Inf))), "{\n  \"a\": [1, null, null]\n}")
})

test_that("join_explain counts dropped rows, not dropped keys, for inner joins", {
  x <- data.frame(id = c(1, 1, 2))
  y <- data.frame(id = 2, w = 1)
  out <- cli::ansi_strip(capture.output(
    join_explain(merge(x, y), x, y, by = "id", type = "inner"),
    type = "message"
  ))
  expect_true(any(grepl("Inner join dropped 2 unmatched left rows", out, fixed = TRUE)))
})

test_that("row-count prediction is vectorised over keys", {
  n <- 20000
  x <- data.frame(id = seq_len(n))
  y <- data.frame(id = rev(seq_len(n)))
  elapsed <- system.time(pred <- joinspy:::.predict_row_counts(x, y, "id"))[["elapsed"]]
  expect_equal(pred$inner, n)
  expect_lt(elapsed, 10)
})
