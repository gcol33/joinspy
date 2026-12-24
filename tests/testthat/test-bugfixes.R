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

test_that("composite key NA rows do not match when NA never matches (#3)", {
  x <- data.frame(k1 = c("a", "b"), k2 = c("x", NA), stringsAsFactors = FALSE)
  y <- data.frame(k1 = c("a", "b"), k2 = c("x", NA),
                  name = c("A", "B"), stringsAsFactors = FALSE)
  # Only (a, x) matches; the (b, NA) rows must not match each other
  pred <- joinspy:::.predict_row_counts(
    x, y, c("k1", "k2"), joinspy:::.key_rule("never")
  )
  expect_equal(pred$inner, 1)
  expect_equal(join_spy(x, y, c("k1", "k2"), na_matches = "never")$expected_rows$inner, 1)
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

# -----------------------------------------------------------------------------
# Predictions follow the join that runs
# -----------------------------------------------------------------------------

join_types <- c("inner", "left", "right", "full")

expect_prediction_matches_backends <- function(x, y, by, ...) {
  backends <- "base"
  if (requireNamespace("dplyr", quietly = TRUE)) backends <- c(backends, "dplyr")
  if (requireNamespace("data.table", quietly = TRUE)) {
    backends <- c(backends, "data.table")
  }
  for (backend in backends) {
    for (type in join_types) {
      res <- joinspy:::.join_spy_impl(
        x, y, by, type = type, verbose = FALSE, backend = backend, ...
      )
      expect_equal(
        attr(res, "join_report")$expected_rows[[type]], nrow(res),
        info = paste(backend, type)
      )
    }
  }
}

test_that("NA keys match NA keys in the predicted row counts, as in the join", {
  x <- data.frame(id = c(1, NA), v = 1:2)
  y <- data.frame(id = c(NA, NA, 1), w = 1:3)

  report <- join_spy(x, y, by = "id")
  expect_equal(report$expected_rows, list(inner = 3, left = 3, right = 3, full = 3))
  expect_equal(report$na_matches, "na")
  expect_equal(report$x_summary$n_na, 1)
  expect_equal(report$y_summary$n_na, 2)
  expect_equal(report$y_summary$n_duplicates, 1)
  expect_equal(report$match_analysis$n_matched, 2)
  na_msgs <- vapply(
    Filter(function(i) i$type == "na", report$issues),
    function(i) i$message, character(1)
  )
  expect_length(na_msgs, 2)
  expect_false(any(grepl("will not match", na_msgs)))

  expect_prediction_matches_backends(x, y, "id")
})

test_that("composite keys with NA components are predicted as the join runs", {
  x <- data.frame(k1 = c("a", "b", "c"), k2 = c("x", NA, NA),
                  stringsAsFactors = FALSE)
  y <- data.frame(k1 = c("a", "b", "d"), k2 = c("x", NA, NA), n = 1:3,
                  stringsAsFactors = FALSE)
  expect_equal(
    join_spy(x, y, by = c("k1", "k2"))$expected_rows,
    list(inner = 2, left = 3, right = 3, full = 4)
  )
  expect_prediction_matches_backends(x, y, c("k1", "k2"))
})

test_that("na_matches = 'never' keeps NA keys unmatched", {
  x <- data.frame(id = c(1, NA), v = 1:2)
  y <- data.frame(id = c(NA, NA, 1), w = 1:3)

  report <- join_spy(x, y, by = "id", na_matches = "never")
  expect_equal(report$expected_rows, list(inner = 1, left = 2, right = 3, full = 4))
  expect_equal(report$na_matches, "never")
  expect_equal(report$y_summary$n_duplicates, 0)
  expect_true(all(grepl(
    "will not match",
    vapply(Filter(function(i) i$type == "na", report$issues),
           function(i) i$message, character(1))
  )))
  expect_error(join_spy(x, y, by = "id", na_matches = "sometimes"))
})

test_that("wrappers predict under the NA arguments passed to the backend", {
  x <- data.frame(id = c(1, NA, NaN), v = 1:3)
  y <- data.frame(id = c(NA, NA, 1, NaN), w = 1:4)

  for (type in join_types) {
    base <- joinspy:::.join_spy_impl(x, y, "id", type, verbose = FALSE,
                                     backend = "base", incomparables = NA)
    expect_equal(attr(base, "join_report")$expected_rows[[type]], nrow(base),
                 info = paste("base", type))
    expect_equal(attr(base, "join_report")$na_matches, "never")
  }

  skip_if_not_installed("dplyr")
  for (type in join_types) {
    res <- joinspy:::.join_spy_impl(x, y, "id", type, verbose = FALSE,
                                    backend = "dplyr", na_matches = "never")
    expect_equal(attr(res, "join_report")$expected_rows[[type]], nrow(res),
                 info = paste("dplyr", type))
  }

  skip_if_not_installed("data.table")
  for (type in join_types) {
    res <- joinspy:::.join_spy_impl(x, y, "id", type, verbose = FALSE,
                                    backend = "data.table", incomparables = NA)
    expect_equal(attr(res, "join_report")$expected_rows[[type]], nrow(res),
                 info = paste("data.table", type))
  }
})

test_that("the verbose wrapper reports the row count as expected with NA keys", {
  x <- data.frame(id = c(1, NA), v = 1:2)
  y <- data.frame(id = c(NA, NA, 1), w = 1:3)
  out <- cli::ansi_strip(capture.output(
    res <- left_join_spy(x, y, by = "id"), type = "message"
  ))
  expect_equal(nrow(res), 3)
  expect_true(any(grepl("3 rows (as expected)", out, fixed = TRUE)))
})

test_that("NA keys count as duplicates for cardinality, as the join pairs them", {
  x <- data.frame(id = c(1, NA, NA), v = 1:3)
  y <- data.frame(id = c(1, NA), w = 1:2)

  expect_equal(suppressMessages(detect_cardinality(x, y, "id")), "n:1")
  expect_equal(
    suppressMessages(detect_cardinality(x, y, "id", na_matches = "never")), "1:1"
  )
  expect_error(join_strict(x, y, by = "id", expect = "1:1"), "Cardinality")
  expect_equal(nrow(join_strict(x, y, by = "id", expect = "n:1")), 3)
  res <- join_strict(x, y, by = "id", expect = "1:1", incomparables = NA)
  expect_equal(nrow(res), 3)
  expect_equal(sum(is.na(res$w)), 2)

  dups <- key_duplicates(x, "id")
  expect_equal(nrow(dups), 2)
  expect_equal(dups$.n_duplicates, c(2L, 2L))

  cart <- suppressMessages(check_cartesian(x, y, "id"))
  expect_equal(cart$total_inner, 3)
  expect_equal(suppressMessages(check_cartesian(x, y, "id", na_matches = "never"))$total_inner, 1)
})

test_that("join_explain describes NA keys under the matching rule", {
  x <- data.frame(id = c(1, NA), v = 1:2)
  y <- data.frame(id = c(NA, NA, 1), w = 1:3)
  explain <- function(...) {
    cli::ansi_strip(capture.output(
      join_explain(merge(x, y, by = "id", ...), x, y, by = "id", ...),
      type = "message"
    ))
  }
  out <- cli::ansi_strip(capture.output(
    res <- join_explain(merge(x, y, by = "id"), x, y, by = "id"),
    type = "message"
  ))
  expect_true(any(grepl("an NA key matches NA keys in the other table", out, fixed = TRUE)))
  expect_true(any(grepl("inferred from row counts", out, fixed = TRUE)) ||
                res$n_result == 3)
  expect_false(any(grepl("do not match", out, fixed = TRUE)))

  out_never <- cli::ansi_strip(capture.output(
    join_explain(merge(x, y, by = "id", incomparables = NA), x, y, by = "id",
                 type = "inner", na_matches = "never"),
    type = "message"
  ))
  expect_true(any(grepl("NA keys do not match", out_never, fixed = TRUE)))
  expect_true(any(grepl("Inner join dropped 1 unmatched left rows", out_never, fixed = TRUE)))
})

test_that("double keys are compared exactly, as the join compares them", {
  x <- data.frame(id = 0.1 + 0.2, a = 1)
  y <- data.frame(id = 0.3, b = 1)
  report <- join_spy(x, y, by = "id")
  expect_equal(report$expected_rows, list(inner = 0, left = 1, right = 1, full = 2))
  expect_equal(report$match_analysis$n_matched, 0)
  expect_prediction_matches_backends(x, y, "id")

  within <- data.frame(id = c(0.1 + 0.2, 0.3, 0.3))
  s <- joinspy:::.summarize_keys(within, "id")
  expect_equal(s$n_unique, 2)
  expect_equal(s$n_duplicates, 1)
  expect_equal(s$n_duplicate_rows, 2)
  expect_equal(nrow(key_duplicates(within, "id")), 2)
})

test_that("composite keys in merge() are predicted on their character form", {
  x <- data.frame(id = 0.1 + 0.2, g = "a", stringsAsFactors = FALSE)
  y <- data.frame(id = 0.3, g = "a", b = 1, stringsAsFactors = FALSE)
  expect_prediction_matches_backends(x, y, c("id", "g"))

  xn <- data.frame(k1 = "b", k2 = "NA", stringsAsFactors = FALSE)
  yn <- data.frame(k1 = "b", k2 = NA_character_, n = 1, stringsAsFactors = FALSE)
  expect_prediction_matches_backends(xn, yn, c("k1", "k2"))

  xi <- data.frame(id = 100000L, g = "a", stringsAsFactors = FALSE)
  yi <- data.frame(id = 1e5, g = "a", b = 1, stringsAsFactors = FALSE)
  expect_prediction_matches_backends(xi, yi, c("id", "g"))
})

test_that("keys of mixed integer, double and factor types follow the join", {
  expect_prediction_matches_backends(
    data.frame(id = c(1L, 2L, NA)), data.frame(id = c(2, 3, NA, NA), w = 1:4), "id"
  )
  x <- data.frame(id = factor(c("a", "b", NA)), stringsAsFactors = FALSE)
  y <- data.frame(id = factor(c("b", "c", NA), levels = c("c", "b")), w = 1:3)
  expect_equal(join_spy(x, y, "id")$expected_rows,
               list(inner = 2, left = 3, right = 3, full = 4))
  expect_equal(nrow(merge(x, y, by = "id", all = TRUE)), 4)
  expect_prediction_matches_backends(
    data.frame(a = 1:3), data.frame(b = c(3, 3, 4), w = 1:3), c(a = "b")
  )
})

test_that("keys that are invalid in their encoding are reported, not fatal", {
  x <- data.frame(id = c("a\xff", "b ", "C"), v = 1:3, stringsAsFactors = FALSE)
  y <- data.frame(id = c("a\xff", "b", "c"), w = 1:3, stringsAsFactors = FALSE)

  expect_no_warning(report <- join_spy(x, y, by = "id"))
  types <- vapply(report$issues, function(i) i$type, character(1))
  expect_equal(sum(types == "invalid_encoding"), 2)
  invalid_x <- Filter(function(i) i$type == "invalid_encoding" && i$table == "x",
                      report$issues)[[1]]
  expect_equal(invalid_x$details, 1L)
  expect_match(invalid_x$message, "1 value(s) that are not valid", fixed = TRUE)
  # the valid values are still checked
  expect_true(all(c("whitespace", "case_mismatch") %in% types))
  expect_equal(report$expected_rows$inner, nrow(merge(x, y, by = "id")))
  expect_no_error(capture.output(print(report), type = "message"))

  expect_no_warning(ok <- key_check(x, y, by = "id", warn = FALSE))
  expect_false(ok)

  expect_no_warning(repaired <- suppressMessages(join_repair(x, by = "id")))
  expect_identical(repaired$id[1], x$id[1])
  expect_equal(repaired$id[2:3], c("b", "C"))
  expect_no_warning(
    lowered <- suppressMessages(join_repair(x, by = "id", standardize_case = "lower"))
  )
  expect_equal(lowered$id[2:3], c("b", "c"))

  sugg <- suppressMessages(suggest_repairs(report))
  expect_true(any(grepl("iconv", sugg, fixed = TRUE)))
  for (s in sugg) expect_silent(parse(text = s))

  enc <- joinspy:::.detect_encoding_issues(c("ok", "a\xff"))
  expect_true(enc$has_issues)
  expect_equal(enc$invalid, 2L)
  expect_false(joinspy:::.detect_encoding_issues(c("ok", NA))$has_issues)
})

test_that("integer vs double precision is checked on whichever side is double", {
  big <- c(1, 2, 2^60)
  right <- joinspy:::.detect_type_mismatch(1:3, big, "a", "b")
  expect_true(right$has_issues)
  expect_equal(right$issues[[1]]$type, "precision")
  expect_match(right$issues[[1]]$message, "'b'", fixed = TRUE)

  left <- joinspy:::.detect_type_mismatch(big, 1:3, "a", "b")
  expect_match(left$issues[[1]]$message, "'a'", fixed = TRUE)

  expect_false(joinspy:::.detect_type_mismatch(1:3, c(1, 2, 3), "a", "b")$has_issues)
  expect_no_warning(
    empty <- joinspy:::.detect_type_mismatch(integer(0), numeric(0), "a", "b")
  )
  expect_false(empty$has_issues)
  expect_false(joinspy:::.detect_type_mismatch(1:2, c(NA_real_, Inf), "a", "b")$has_issues)

  report <- join_spy(data.frame(id = 1:3), data.frame(id = big), by = "id")
  prec <- Filter(function(i) i$type == "precision", report$issues)
  expect_length(prec, 1)
})

test_that("key columns of different date and duration classes follow the join", {
  utc <- as.POSIXct("2024-10-27 00:30:00", tz = "UTC") + c(0, 3600)
  vienna <- utc
  attr(vienna, "tzone") <- "Europe/Vienna"
  x <- data.frame(k = utc, g = 1)
  y <- data.frame(k = vienna, g = 1, w = 1:2)
  expect_prediction_matches_backends(x, y, "k")
  expect_prediction_matches_backends(x, y, c("k", "g"))

  day <- data.frame(k = as.Date("2024-01-01"))
  midnight <- data.frame(k = as.POSIXct("2024-01-01", tz = "UTC"), w = 1)
  expect_prediction_matches_backends(day, midnight, "k")

  minutes <- data.frame(k = as.difftime(c(60, 120), units = "mins"))
  hours <- data.frame(k = as.difftime(1:2, units = "hours"), w = 1:2)
  expect_prediction_matches_backends(minutes, hours, "k")

  morning <- data.frame(k = as.Date(19000.25))
  evening <- data.frame(k = as.Date(19000.75), w = 1)
  expect_prediction_matches_backends(morning, evening, "k")
})

test_that("incomparables = FALSE lets every value match in merge()", {
  x <- data.frame(k = c(0, 1, 2), v = 1:3)
  y <- data.frame(k = c(0, 1, 1), w = 1:3)
  for (type in join_types) {
    res <- joinspy:::.join_spy_impl(x, y, "k", type, verbose = FALSE,
                                    backend = "base", incomparables = FALSE)
    expect_equal(attr(res, "join_report")$expected_rows[[type]], nrow(res), info = type)
  }
})

test_that("the per-column breakdown treats NA keys as the join does", {
  x <- data.frame(a = c("p", "q"), b = c(NA, NA))
  by <- c("a", "b")
  b <- join_spy(x, x, by)$multicolumn_analysis$column_analysis$b
  expect_equal(b$matched, 1)
  expect_equal(b$match_rate, 1)
  never <- join_spy(x, x, by, na_matches = "never")$multicolumn_analysis$column_analysis$b
  expect_equal(never$x_unique, 0)
  expect_true(is.na(never$match_rate))
})

test_that("strings marked as bytes are reported and left alone by the repair", {
  raw_key <- "a\xff"
  Encoding(raw_key) <- "bytes"
  x <- data.frame(id = c(raw_key, "b "), stringsAsFactors = FALSE)
  y <- data.frame(id = c("a", "b"), w = 1:2, stringsAsFactors = FALSE)

  report <- join_spy(x, y, by = "id")
  types <- vapply(report$issues, function(i) i$type, character(1))
  expect_true(all(c("invalid_encoding", "whitespace") %in% types))

  repaired <- suppressMessages(join_repair(x, by = "id"))
  expect_identical(Encoding(repaired$id[1]), "bytes")
  expect_identical(charToRaw(repaired$id[1]), charToRaw(raw_key))
  expect_equal(repaired$id[2], "b")
})
