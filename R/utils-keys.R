# =============================================================================
# Shared Key-Handling Helpers
# =============================================================================

#' Resolve a possibly-named `by` into left and right column names
#'
#' @param by Character vector of join columns, optionally named for joins where
#'   column names differ (e.g., `c(id = "customer_id")`). An unnamed element of
#'   a partially named vector uses the same column name on both sides.
#' @return A list with elements `x` (left columns) and `y` (right columns).
#' @keywords internal
.resolve_by <- function(by) {
  nms <- names(by)
  if (is.null(nms)) {
    return(list(x = by, y = by))
  }
  y <- unname(by)
  named <- !is.na(nms) & nzchar(nms)
  list(x = ifelse(named, nms, y), y = y)
}

#' Describe the join columns for display
#'
#' @param by Join columns, see [.resolve_by()].
#' @return A single string; a pair of differently named columns is shown as
#'   `left = right`.
#' @keywords internal
.format_by <- function(by) {
  cols <- .resolve_by(by)
  paste(
    ifelse(cols$x == cols$y, cols$x, paste0(cols$x, " = ", cols$y)),
    collapse = ", "
  )
}

#' Validate that an object is a data frame
#'
#' @param x Object to check.
#' @param arg Argument name used in the error message.
#' @param call Environment to attribute the error to.
#' @return Invisibly, `x`.
#' @keywords internal
.validate_df <- function(x, arg, call = rlang::caller_env()) {
  if (!is.data.frame(x)) {
    cli_abort("{.arg {arg}} must be a data frame.", call = call)
  }
  invisible(x)
}

#' Check that columns exist in a data frame
#'
#' @param df Data frame to check.
#' @param cols Column names that must be present.
#' @param side Optional side label (`"x"` or `"y"`) for the error message.
#' @param call Environment to attribute the error to.
#' @return Invisibly, `cols`.
#' @keywords internal
.check_cols <- function(df, cols, side = NULL, call = rlang::caller_env()) {
  missing <- setdiff(cols, names(df))
  if (length(missing) > 0) {
    where <- if (is.null(side)) "" else paste0(" in ", side)
    cli_abort("Column(s) not found{where}: {.val {missing}}", call = call)
  }
  invisible(cols)
}

#' Rule for which key values can match in a join
#'
#' By default every value matches its equal in the other table, `NA` included:
#' `merge()`, 'dplyr' joins and 'data.table' joins all pair an `NA` key with an
#' `NA` key unless told otherwise.
#'
#' @param na_matches `"na"` (default) lets missing keys match each other;
#'   `"never"` makes a row with a missing value (`NA` or `NaN`) in any key
#'   column unmatchable, as `na_matches = "never"` does in 'dplyr'.
#' @return A list with elements `na_matches`, `unmatchable` (`NULL`, or a
#'   function flagging the values of a key column that never match), `drop`
#'   (whether rows with unmatchable keys are removed from the result instead
#'   of being kept as unmatched rows) and `as_text` (whether key values are
#'   compared through their character form).
#' @keywords internal
.key_rule <- function(na_matches = "na") {
  list(
    na_matches = na_matches,
    unmatchable = if (na_matches == "never") is.na else NULL,
    drop = FALSE,
    as_text = FALSE
  )
}

#' Key-matching rule of a join as the backend will run it
#'
#' Translates the arguments forwarded to the join function into the rule the
#' diagnostics use, so that the report describes the join that is performed.
#' 'dplyr' takes `na_matches`. `merge()` takes `incomparables`, a set of values
#' that never match; 'data.table' removes rows holding such values from both
#' tables. `merge()` on several columns compares the pasted character form of
#' the key values.
#'
#' @param backend Resolved backend: `"base"`, `"dplyr"` or `"data.table"`.
#' @param by Join columns.
#' @param args List of the extra arguments passed to the join function.
#' @return A rule as returned by [.key_rule()].
#' @keywords internal
.join_key_rule <- function(backend, by, args = list()) {
  if (backend == "dplyr") {
    never <- identical(args$na_matches, "never")
    return(.key_rule(if (never) "never" else "na"))
  }

  rule <- .key_rule()
  rule$as_text <- backend == "base" && length(by) > 1L
  incomparables <- args$incomparables
  if (!is.null(incomparables)) {
    rule$unmatchable <- function(v) v %in% incomparables
    rule$drop <- backend == "data.table"
    if (anyNA(incomparables)) rule$na_matches <- "never"
  }
  rule
}

#' Extract key columns as plain vectors
#'
#' Factors are returned as character, since joins match factor keys on their
#' labels.
#'
#' @param data Data frame.
#' @param cols Column name(s) forming the key.
#' @return An unnamed list with one vector per key column.
#' @keywords internal
.key_columns <- function(data, cols) {
  lapply(cols, function(col) {
    v <- data[[col]]
    if (is.factor(v)) as.character(v) else v
  })
}

#' Flag rows by a property of their key values
#'
#' A row is flagged when any of its key components is; by default, when the
#' key has a missing component.
#'
#' @param cols List of key columns, as returned by [.key_columns()].
#' @param flag Function returning a logical vector for one key column.
#' @return Logical vector with one element per row.
#' @keywords internal
.key_flag_rows <- function(cols, flag = is.na) {
  Reduce(`|`, lapply(cols, function(v) as.logical(flag(v))))
}

#' Number the distinct values of one key column across two tables
#'
#' Values are compared as `match()` compares them: doubles exactly, `NA` equal
#' to `NA`, `NaN` equal to `NaN`, and values of different types after the
#' usual coercion.
#'
#' @param xv Key column from the left table.
#' @param yv Key column from the right table.
#' @param as_text Compare the character form of the values, taken after
#'   coercing both columns to a common type, with `NA` as the string `"NA"`.
#' @return A list with integer vectors `x` and `y`: equal values share an id.
#' @keywords internal
.joint_ids <- function(xv, yv, as_text = FALSE) {
  if (as_text) {
    both <- as.character(c(xv, yv))
    both[is.na(both)] <- "NA"
    xv <- both[seq_along(xv)]
    yv <- both[length(xv) + seq_along(yv)]
  }
  x_values <- unique(xv)
  xi <- match(xv, x_values)
  yi <- match(yv, x_values)
  y_new <- is.na(yi)
  if (any(y_new)) {
    y_values <- unique(yv[y_new])
    yi[y_new] <- length(x_values) + match(yv[y_new], y_values)
  }
  list(x = xi, y = yi)
}

#' Index the join keys of two tables
#'
#' Gives every distinct key (a combination of values over all key columns) an
#' integer id shared by both tables. Rows that cannot match under `rule` get
#' `NA`.
#'
#' @param x Left data frame.
#' @param y Right data frame, or `NULL` to index the keys of `x` alone.
#' @param x_by Key column name(s) in `x`.
#' @param y_by Key column name(s) in `y`.
#' @param rule Matching rule, see [.key_rule()].
#' @return A list with integer id vectors `x` and `y` (one element per row)
#'   and `n`, the number of distinct keys.
#' @keywords internal
.key_index <- function(x, y, x_by, y_by = x_by, rule = .key_rule()) {
  x_cols <- .key_columns(x, x_by)
  y_cols <- if (is.null(y)) {
    lapply(x_cols, function(v) v[0L])
  } else {
    .key_columns(y, y_by)
  }

  ids <- Map(.joint_ids, x_cols, y_cols, as_text = rule$as_text)
  if (length(ids) > 1L) {
    combine <- function(side) {
      do.call(paste, c(lapply(ids, `[[`, side), sep = " "))
    }
    ids <- list(.joint_ids(combine("x"), combine("y")))
  }
  xi <- ids[[1]]$x
  yi <- ids[[1]]$y
  n <- max(0L, xi, yi)

  if (!is.null(rule$unmatchable)) {
    xi[.key_flag_rows(x_cols, rule$unmatchable)] <- NA_integer_
    yi[.key_flag_rows(y_cols, rule$unmatchable)] <- NA_integer_
  }

  list(x = xi, y = yi, n = n)
}

#' Count the rows per key in two tables
#'
#' @inheritParams .key_index
#' @return A list with `index` (see [.key_index()]), the per-key row counts
#'   `x` and `y`, and `x_unmatchable` / `y_unmatchable`: the number of rows
#'   that cannot match and stay in an outer join as unmatched rows.
#' @keywords internal
.key_counts <- function(x, y, x_by, y_by = x_by, rule = .key_rule()) {
  index <- .key_index(x, y, x_by, y_by, rule)
  kept <- function(ids) if (rule$drop) 0L else sum(is.na(ids))
  list(
    index = index,
    x = tabulate(index$x, nbins = index$n),
    y = tabulate(index$y, nbins = index$n),
    x_unmatchable = kept(index$x),
    y_unmatchable = kept(index$y)
  )
}

#' Build a single vector of key values from one or more columns
#'
#' A single key column is returned as it is. For composite keys the components
#' are pasted with a unit separator. The result names and displays keys; keys
#' are compared through [.key_index()].
#'
#' @param data Data frame.
#' @param cols Column name(s) forming the key.
#' @return A vector with one key value per row.
#' @keywords internal
.make_key <- function(data, cols) {
  if (length(cols) == 1) {
    return(data[[cols]])
  }
  do.call(paste, c(.key_columns(data, cols), sep = "\x1F"))
}

#' Classify the cardinality relationship from per-side duplicate flags
#'
#' @param x_has_dups Logical: the left table has duplicate keys.
#' @param y_has_dups Logical: the right table has duplicate keys.
#' @return One of `"1:1"`, `"1:n"`, `"n:1"`, `"n:m"`.
#' @keywords internal
.classify_cardinality <- function(x_has_dups, y_has_dups) {
  if (x_has_dups && y_has_dups) {
    "n:m"
  } else if (x_has_dups) {
    "n:1"
  } else if (y_has_dups) {
    "1:n"
  } else {
    "1:1"
  }
}
