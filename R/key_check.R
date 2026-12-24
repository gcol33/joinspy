# =============================================================================
# Quick Key Quality Assessment
# =============================================================================

#' Quick Key Quality Check
#'
#' A fast check of join key quality that returns a simple pass/fail status
#' with a brief summary. Use this for quick validation; use [join_spy()] for
#' detailed diagnostics.
#'
#' @param x A data frame (left table in the join).
#' @param y A data frame (right table in the join).
#' @param by A character vector of column names to join by.
#' @param warn Logical. If `TRUE` (default), prints warnings for detected issues.
#'   Set to `FALSE` for silent operation.
#' @param na_matches How the join treats missing keys: `"na"` (default) matches
#'   `NA` to `NA`, `"never"` leaves keys with a missing value unmatched. See
#'   [join_spy()].
#'
#' @return Invisibly returns a logical: `TRUE` if no issues detected, `FALSE` otherwise.
#'   Also prints a brief status message unless `warn = FALSE`.
#'
#' @examples
#' orders <- data.frame(id = c(1, 2, 2, 3), value = 1:4)
#' customers <- data.frame(id = c(1, 2, 4), name = c("A", "B", "D"))
#'
#' # Quick check
#' key_check(orders, customers, by = "id")
#'
#' # Silent check
#' is_ok <- key_check(orders, customers, by = "id", warn = FALSE)
#'
#' @seealso [join_spy()], [key_duplicates()]
#' @export
key_check <- function(x, y, by, warn = TRUE, na_matches = c("na", "never")) {
  na_matches <- match.arg(na_matches)
  rule <- .key_rule(na_matches)

  # Validate inputs
  .validate_df(x, "x")
  .validate_df(y, "y")

  # Handle named by vector (e.g., c("id" = "customer_id"))
  resolved <- .resolve_by(by)
  x_by <- resolved$x
  y_by <- resolved$y

  # Check columns exist
  .check_cols(x, x_by, "x")
  .check_cols(y, y_by, "y")

  issues <- character(0)

  # Get key summaries
  x_summary <- .summarize_keys(x, x_by, rule)
  y_summary <- .summarize_keys(y, y_by, rule)

  # Check for duplicates

  if (x_summary$n_duplicates > 0) {
    issues <- c(issues, sprintf(
      "Left table has %d duplicate key(s) (%d rows affected)",
      x_summary$n_duplicates, x_summary$n_duplicate_rows
    ))
  }
  if (y_summary$n_duplicates > 0) {
    issues <- c(issues, sprintf(
      "Right table has %d duplicate key(s) (%d rows affected)",
      y_summary$n_duplicates, y_summary$n_duplicate_rows
    ))
  }

  # Check for NAs
  if (x_summary$n_na > 0) {
    issues <- c(issues, sprintf("Left table has %d NA key(s)", x_summary$n_na))
  }
  if (y_summary$n_na > 0) {
    issues <- c(issues, sprintf("Right table has %d NA key(s)", y_summary$n_na))
  }

  # Check string issues (only for character columns)
  for (i in seq_along(x_by)) {
    if (is.character(x[[x_by[i]]])) {
      ws <- .detect_whitespace(x[[x_by[i]]])
      if (ws$has_issues) {
        issues <- c(issues, sprintf(
          "Left table column '%s' has whitespace issues (%d values)",
          x_by[i], length(ws$affected_values)
        ))
      }
    }
    if (is.character(y[[y_by[i]]])) {
      ws <- .detect_whitespace(y[[y_by[i]]])
      if (ws$has_issues) {
        issues <- c(issues, sprintf(
          "Right table column '%s' has whitespace issues (%d values)",
          y_by[i], length(ws$affected_values)
        ))
      }
    }

    # Case mismatch check
    if (is.character(x[[x_by[i]]]) && is.character(y[[y_by[i]]])) {
      cm <- .detect_case_mismatch(x[[x_by[i]]], y[[y_by[i]]])
      if (cm$has_issues) {
        issues <- c(issues, sprintf(
          "Column '%s'/'%s' has %d case mismatch(es)",
          x_by[i], y_by[i], nrow(cm$mismatches)
        ))
      }
    }
  }

  is_ok <- length(issues) == 0

  if (warn) {
    if (is_ok) {
      cli_alert_success("Key check passed: no issues detected")
    } else {
      cli_alert_warning("Key check found {length(issues)} issue(s):")
      for (issue in issues) {
        cli_alert_danger("{issue}")
      }
    }
  }

  invisible(is_ok)
}


#' Find Duplicate Keys
#'
#' Identifies rows with duplicate values in the specified key columns.
#' Returns a data frame containing only the rows with duplicated keys,
#' along with a count of occurrences. Missing values count as key values, as
#' they do in `duplicated()` and in joins: two rows with an `NA` key are
#' duplicates of each other.
#'
#' @param data A data frame.
#' @param by A character vector of column names to check for duplicates.
#' @param keep Character. Which duplicates to return:
#' \describe{
#'   \item{"all"}{Return all rows with duplicated keys (default)}
#'   \item{"first"}{Return only the first occurrence of each duplicate}
#'   \item{"last"}{Return only the last occurrence of each duplicate}
#' }
#'
#' @return A data frame containing the duplicated rows, with an additional
#'   column `.n_duplicates` showing how many times each key appears.
#'   Returns an empty data frame (0 rows) if no duplicates found.
#'
#' @examples
#' df <- data.frame(
#'   id = c(1, 2, 2, 3, 3, 3, 4),
#'   value = letters[1:7]
#' )
#'
#' # Find all duplicates
#' key_duplicates(df, by = "id")
#'
#' # Find first occurrence only
#' key_duplicates(df, by = "id", keep = "first")
#'
#' @seealso [key_check()], [join_spy()]
#' @export
key_duplicates <- function(data, by, keep = c("all", "first", "last")) {
  keep <- match.arg(keep)

  .validate_df(data, "data")

  # Check columns exist
  .check_cols(data, by)

  # Count the rows of each key; a missing value is a key value like any other
  ids <- .key_index(data, NULL, by)$x
  n_per_row <- tabulate(ids)[ids]
  is_dup <- n_per_row > 1

  if (!any(is_dup)) {
    # Return empty data frame with same structure plus .n_duplicates
    result <- data[0, , drop = FALSE]
    result$.n_duplicates <- integer(0)
    return(result)
  }

  dup_data <- data[is_dup, , drop = FALSE]
  dup_keys_vec <- ids[is_dup]

  # Add count column
  dup_data$.n_duplicates <- n_per_row[is_dup]

  # Handle keep argument
  if (keep == "all") {
    return(dup_data)
  }

  # For first/last, keep only one row per key
  if (keep == "first") {
    keep_idx <- !duplicated(dup_keys_vec)
  } else {
    keep_idx <- !duplicated(dup_keys_vec, fromLast = TRUE)
  }

  dup_data[keep_idx, , drop = FALSE]
}
