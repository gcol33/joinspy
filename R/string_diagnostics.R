# =============================================================================
# String Diagnostic Utilities
# =============================================================================

#' Flag Strings That Can Be Read as Text
#'
#' Pattern matching, case conversion and character counting fail on, or alter,
#' strings whose bytes are not valid in their declared encoding and strings
#' marked as `"bytes"`, which have no encoding.
#'
#' @param x A character vector.
#' @return Logical vector, `TRUE` for readable strings and for `NA`.
#' @keywords internal
.is_readable <- function(x) {
  validEnc(x) & Encoding(x) != "bytes"
}

#' Blank Out Strings That Are Invalid in Their Encoding
#'
#' The string checks run on the readable values, see [.is_readable()]; the
#' others are reported by [.detect_encoding_issues()].
#'
#' @param x A character vector.
#' @return `x` with invalid strings replaced by `NA`.
#' @keywords internal
.valid_strings <- function(x) {
  x[!.is_readable(x)] <- NA_character_
  x
}

#' Detect Whitespace Issues in Keys
#'
#' Checks for leading or trailing whitespace in character vectors.
#'
#' @param x A character vector to check.
#' @return A list with:
#' \describe{
#'   \item{has_issues}{Logical indicating if whitespace issues found}
#'   \item{leading}{Indices of values with leading whitespace}
#'   \item{trailing}{Indices of values with trailing whitespace}
#'   \item{affected_values}{Unique values with whitespace issues}
#' }
#' @keywords internal
.detect_whitespace <- function(x) {
  if (!is.character(x)) {
    return(list(
      has_issues = FALSE,
      leading = integer(0),
      trailing = integer(0),
      affected_values = character(0)
    ))
  }

  x <- .valid_strings(x)
  leading <- which(grepl("^\\s+", x))
  trailing <- which(grepl("\\s+$", x))
  affected_idx <- unique(c(leading, trailing))

  list(
    has_issues = length(affected_idx) > 0,
    leading = leading,
    trailing = trailing,
    affected_values = unique(x[affected_idx])
  )
}

#' Detect Case Mismatches Between Keys
#'
#' Finds keys that would match if case-insensitive but don't match case-sensitive.
#'
#' @param x A character vector (keys from left table).
#' @param y A character vector (keys from right table).
#' @return A list with:
#' \describe{
#'   \item{has_issues}{Logical indicating if case mismatches found}
#'   \item{mismatches}{Data frame of key pairs that differ only by case}
#' }
#' @keywords internal
.detect_case_mismatch <- function(x, y) {
  if (!is.character(x) || !is.character(y)) {
    return(list(has_issues = FALSE, mismatches = data.frame()))
  }

  x <- .valid_strings(x)
  y <- .valid_strings(y)
  x_unique <- unique(x[!is.na(x)])
  y_unique <- unique(y[!is.na(y)])

  # Find keys in x that don't match y exactly but would match case-insensitively
  x_lower <- tolower(x_unique)
  y_lower <- tolower(y_unique)

  # Keys in x that have no exact match but have case-insensitive match
  no_exact <- x_unique[!x_unique %in% y_unique]
  has_case_match <- no_exact[x_lower[!x_unique %in% y_unique] %in% y_lower]

  if (length(has_case_match) == 0) {
    return(list(has_issues = FALSE, mismatches = data.frame()))
  }

  # Build mismatch pairs
  mismatches <- lapply(has_case_match, function(key) {
    y_matches <- y_unique[tolower(y_unique) == tolower(key)]
    data.frame(
      x_key = key,
      y_key = y_matches,
      stringsAsFactors = FALSE
    )
  })
  mismatches <- do.call(rbind, mismatches)

  list(
    has_issues = TRUE,
    mismatches = mismatches
  )
}

#' Detect Encoding Issues in Keys
#'
#' Checks for encoding inconsistencies, invisible Unicode characters and
#' strings that are not valid in their declared encoding.
#'
#' @param x A character vector to check.
#' @return A list with:
#' \describe{
#'   \item{has_issues}{Logical indicating if any encoding issue was found}
#'   \item{mixed_encoding}{Logical if multiple encodings detected}
#'   \item{invisible_chars}{Indices of values with invisible Unicode}
#'   \item{affected_values}{Values with invisible Unicode}
#'   \item{invalid}{Indices of values that are not valid in their encoding}
#' }
#' @keywords internal
.detect_encoding_issues <- function(x) {
  if (!is.character(x)) {
    return(list(
      has_issues = FALSE,
      mixed_encoding = FALSE,
      invisible_chars = integer(0),
      affected_values = character(0),
      invalid = integer(0)
    ))
  }

  # Check for mixed encodings
  encodings <- Encoding(x)
  mixed <- length(unique(encodings[encodings != "unknown"])) > 1

  invalid_idx <- which(!.is_readable(x))
  x <- .valid_strings(x)

  # Check for invisible Unicode characters (zero-width spaces, etc.)
  # Common invisible characters:
  # \u200B zero-width space
  # \u200C zero-width non-joiner
  # \u200D zero-width joiner
  # \uFEFF byte order mark
  # \u00A0 non-breaking space (looks like space but isn't)
  invisible_pattern <- "[\u200B\u200C\u200D\uFEFF\u00A0]"
  invisible_idx <- which(grepl(invisible_pattern, x, perl = TRUE))

  has_issues <- mixed || length(invisible_idx) > 0 || length(invalid_idx) > 0

  list(
    has_issues = has_issues,
    mixed_encoding = mixed,
    invisible_chars = invisible_idx,
    affected_values = if (length(invisible_idx) > 0) unique(x[invisible_idx]) else character(0),
    invalid = invalid_idx
  )
}

#' Summarize Key Column
#'
#' Creates a summary of a key column or composite key.
#'
#' @param data A data frame.
#' @param by Column name(s) to summarize.
#' @param rule Matching rule, see [.key_rule()]. Keys that cannot match are
#'   left out of the unique and duplicate counts.
#' @return A list with summary statistics. `n_na` counts the rows with a
#'   missing value in any key column.
#' @keywords internal
.summarize_keys <- function(data, by, rule = .key_rule()) {
  ids <- .key_index(data, NULL, by, rule = rule)$x
  key_counts <- tabulate(ids)
  duplicated_ids <- which(key_counts > 1)

  list(
    n_rows = nrow(data),
    n_unique = sum(key_counts > 0),
    n_duplicates = length(duplicated_ids),
    n_duplicate_rows = sum(key_counts[duplicated_ids]),
    n_na = sum(.key_flag_rows(.key_columns(data, by))),
    duplicate_keys = as.character(.make_key(data, by)[match(duplicated_ids, ids)])
  )
}

#' Analyze Match Between Two Key Sets
#'
#' Compares keys from two tables to determine overlap.
#'
#' @param counts Per-key row counts of both tables, from [.key_counts()].
#' @param x_keys Key value per row of the left table, from [.make_key()].
#' @param y_keys Key value per row of the right table.
#' @return A list with match analysis.
#' @keywords internal
.analyze_match <- function(counts, x_keys, y_keys) {
  in_x <- counts$x > 0
  in_y <- counts$y > 0
  key_values <- function(selected, ids, keys) keys[match(which(selected), ids)]

  matched <- key_values(in_x & in_y, counts$index$x, x_keys)
  left_only <- key_values(in_x & !in_y, counts$index$x, x_keys)
  right_only <- key_values(in_y & !in_x, counts$index$y, y_keys)

  # Match rate: proportion of left table keys that have a match
  match_rate <- if (any(in_x)) {
    length(matched) / sum(in_x)
  } else {
    NA_real_
  }

  list(
    n_matched = length(matched),
    n_left_only = length(left_only),
    n_right_only = length(right_only),
    match_rate = match_rate,
    matched_keys = matched,
    left_only_keys = left_only,
    right_only_keys = right_only
  )
}

#' Row Counts of Each Join Type From Per-Key Counts
#'
#' @param counts Per-key row counts of both tables, from [.key_counts()].
#' @return A list with the row counts of the inner, left, right and full join.
#' @keywords internal
.predict_rows <- function(counts) {
  # Inner join: sum over keys of the product of the two tables' counts
  inner <- sum(as.numeric(counts$x) * as.numeric(counts$y))

  # Outer joins keep the rows without a partner
  x_unmatched <- sum(counts$x[counts$y == 0]) + counts$x_unmatchable
  y_unmatched <- sum(counts$y[counts$x == 0]) + counts$y_unmatchable

  list(
    inner = inner,
    left = inner + x_unmatched,
    right = inner + y_unmatched,
    full = inner + x_unmatched + y_unmatched
  )
}

#' Predict Row Counts for Different Join Types
#'
#' Computes the number of rows that will result from different join types.
#'
#' @param x A data frame (left table).
#' @param y A data frame (right table).
#' @param by Column names to join by.
#' @param rule Matching rule, see [.key_rule()].
#' @return A list with predicted row counts.
#' @keywords internal
.predict_row_counts <- function(x, y, by, rule = .key_rule()) {
  resolved <- .resolve_by(by)
  .predict_rows(.key_counts(x, y, resolved$x, resolved$y, rule))
}

# =============================================================================
# Phase 2: Enhanced Detection Utilities
# =============================================================================

#' Detect Type Mismatches Between Key Columns
#'
#' Checks if key columns have compatible types for joining.
#'
#' @param x_col Column from left table.
#' @param y_col Column from right table.
#' @param x_name Name of left column.
#' @param y_name Name of right column.
#' @return A list with type mismatch information.
#' @keywords internal
.detect_type_mismatch <- function(x_col, y_col, x_name, y_name) {
  x_class <- class(x_col)[1]
  y_class <- class(y_col)[1]

  issues <- list()

 # Character vs factor
  if ((x_class == "character" && y_class == "factor") ||
      (x_class == "factor" && y_class == "character")) {
    issues <- c(issues, list(list(
      type = "type_mismatch",
      severity = "info",
      message = sprintf(
        "Type difference: '%s' is %s, '%s' is %s (will be coerced)",
        x_name, x_class, y_name, y_class
      )
    )))
  }

  # Numeric vs character (potential issue)
  if ((is.numeric(x_col) && is.character(y_col)) ||
      (is.character(x_col) && is.numeric(y_col))) {
    issues <- c(issues, list(list(
      type = "type_mismatch",
      severity = "warning",
      message = sprintf(
        "Type mismatch: '%s' is %s, '%s' is %s - may cause unexpected results",
        x_name, x_class, y_name, y_class
      )
    )))
  }

  # Integer vs double: doubles above 2^53 no longer represent every integer,
  # so large ids held in the double column may have been rounded
  if ((x_class == "integer" && y_class == "numeric") ||
      (x_class == "numeric" && y_class == "integer")) {
    double_is_x <- x_class == "numeric"
    double_col <- if (double_is_x) x_col else y_col
    max_val <- suppressWarnings(max(abs(double_col), na.rm = TRUE))
    if (is.finite(max_val) && max_val > 2^53) {
      issues <- c(issues, list(list(
        type = "precision",
        severity = "warning",
        message = sprintf(
          "Large numeric values in '%s' may lose precision",
          if (double_is_x) x_name else y_name
        )
      )))
    }
  }

  list(
    has_issues = length(issues) > 0,
    issues = issues
  )
}

#' Detect Factor Level Mismatches
#'
#' Checks if factor columns have mismatched levels.
#'
#' @param x_col Factor column from left table.
#' @param y_col Factor column from right table.
#' @param x_name Name of left column.
#' @param y_name Name of right column.
#' @return A list with factor mismatch information.
#' @keywords internal
.detect_factor_mismatch <- function(x_col, y_col, x_name, y_name) {
  if (!is.factor(x_col) || !is.factor(y_col)) {
    return(list(has_issues = FALSE, issues = list()))
  }

  x_levels <- levels(x_col)
  y_levels <- levels(y_col)

  # Levels in x but not y
  x_only <- setdiff(x_levels, y_levels)
  # Levels in y but not x
  y_only <- setdiff(y_levels, x_levels)

  issues <- list()

  if (length(x_only) > 0 || length(y_only) > 0) {
    msg_parts <- character(0)
    if (length(x_only) > 0) {
      msg_parts <- c(msg_parts, sprintf(
        "%d level(s) only in '%s'",
        length(x_only), x_name
      ))
    }
    if (length(y_only) > 0) {
      msg_parts <- c(msg_parts, sprintf(
        "%d level(s) only in '%s'",
        length(y_only), y_name
      ))
    }

    issues <- c(issues, list(list(
      type = "factor_levels",
      severity = "info",
      message = paste("Factor level mismatch:", paste(msg_parts, collapse = ", ")),
      x_only_levels = x_only,
      y_only_levels = y_only
    )))
  }

  list(
    has_issues = length(issues) > 0,
    issues = issues
  )
}

#' Detect Empty Strings in Keys
#'
#' Checks for empty strings which behave differently from NA in joins.
#'
#' @param x A character vector to check.
#' @return A list with empty string detection results.
#' @keywords internal
.detect_empty_strings <- function(x) {
  if (!is.character(x)) {
    return(list(
      has_issues = FALSE,
      n_empty = 0,
      indices = integer(0)
    ))
  }

  empty_idx <- which(x == "" & !is.na(x))

  list(
    has_issues = length(empty_idx) > 0,
    n_empty = length(empty_idx),
    indices = empty_idx
  )
}

#' Detect Numeric Precision Issues
#'
#' Checks for floating-point keys that may not match exactly.
#'
#' @param x A numeric vector to check.
#' @return A list with precision issue detection results.
#' @keywords internal
.detect_numeric_precision <- function(x) {
  if (!is.numeric(x) || is.integer(x)) {
    return(list(has_issues = FALSE, issues = list()))
  }

  issues <- list()

 # Check for non-integer doubles (potential floating-point comparison issues)
  non_na <- x[!is.na(x)]
  if (length(non_na) > 0) {
    has_decimals <- any(non_na != floor(non_na))
    if (has_decimals) {
      issues <- c(issues, list(list(
        type = "float_precision",
        severity = "warning",
        message = "Floating-point key values may not match exactly due to precision"
      )))
    }

    # Check for very large numbers
    max_val <- max(abs(non_na), na.rm = TRUE)
    if (!is.na(max_val) && max_val > 2^53) {
      issues <- c(issues, list(list(
        type = "large_numeric",
        severity = "warning",
        message = "Very large numeric values may lose precision"
      )))
    }
  }

  list(
    has_issues = length(issues) > 0,
    issues = issues
  )
}

#' Calculate 'Levenshtein' Distance
#'
#' Simple implementation for detecting near-matches.
#'
#' @param s1 First string.
#' @param s2 Second string.
#' @return Integer distance.
#' @keywords internal
.levenshtein <- function(s1, s2) {
  if (s1 == s2) return(0L)

  n1 <- nchar(s1)
  n2 <- nchar(s2)

  if (n1 == 0) return(n2)
  if (n2 == 0) return(n1)

  # Use R's built-in adist for efficiency
  as.integer(adist(s1, s2)[1, 1])
}

#' Detect Near-Matches Between Keys
#'
#' Finds keys that almost match (small edit distance).
#'
#' @param x_keys Unique keys from left table.
#' @param y_keys Unique keys from right table.
#' @param max_distance Maximum 'Levenshtein' distance to consider a near-match.
#' @param max_candidates Maximum number of near-match candidates to return.
#' @return A list with near-match information.
#' @keywords internal
.detect_near_matches <- function(x_keys, y_keys, max_distance = 2, max_candidates = 10) {
  if (!is.character(x_keys) || !is.character(y_keys)) {
    return(list(has_issues = FALSE, near_matches = data.frame()))
  }

  x_keys <- .valid_strings(x_keys)
  y_keys <- .valid_strings(y_keys)

  # Only look at unmatched keys
  x_unmatched <- setdiff(x_keys, y_keys)
  x_unmatched <- x_unmatched[!is.na(x_unmatched)]

  if (length(x_unmatched) == 0 || length(y_keys) == 0) {
    return(list(has_issues = FALSE, near_matches = data.frame()))
  }

  y_unique <- unique(y_keys[!is.na(y_keys)])

  # Limit search for performance
  x_sample <- head(x_unmatched, 50)
  y_sample <- head(y_unique, 100)

  near_matches <- data.frame(
    x_key = character(0),
    y_key = character(0),
    distance = integer(0),
    stringsAsFactors = FALSE
  )

  for (x_key in x_sample) {
    # Skip very short strings (too many false positives)
    if (nchar(x_key) < 3) next

    for (y_key in y_sample) {
      # Quick length check to skip obviously different strings
      len_diff <- abs(nchar(x_key) - nchar(y_key))
      if (len_diff > max_distance) next

      dist <- .levenshtein(x_key, y_key)
      if (dist > 0 && dist <= max_distance) {
        near_matches <- rbind(near_matches, data.frame(
          x_key = x_key,
          y_key = y_key,
          distance = dist,
          stringsAsFactors = FALSE
        ))
      }
    }

    if (nrow(near_matches) >= max_candidates) break
  }

  # Sort by distance
  if (nrow(near_matches) > 0) {
    near_matches <- near_matches[order(near_matches$distance), ]
    near_matches <- head(near_matches, max_candidates)
  }

  list(
    has_issues = nrow(near_matches) > 0,
    near_matches = near_matches
  )
}

#' Analyze Multi-Column Key Breakdown
#'
#' For composite keys, determines which column(s) cause mismatches.
#'
#' @param x Data frame (left table).
#' @param y Data frame (right table).
#' @param x_by Column names in x.
#' @param y_by Column names in y.
#' @param rule Matching rule, see [.key_rule()]. Values that cannot match are
#'   left out of the counts.
#' @return A list with per-column match analysis.
#' @keywords internal
.analyze_multicolumn_keys <- function(x, y, x_by, y_by, rule = .key_rule()) {
  if (length(x_by) < 2) {
    return(list(is_multicolumn = FALSE, column_analysis = list()))
  }

  column_analysis <- list()

  for (i in seq_along(x_by)) {
    x_col <- x_by[i]
    y_col <- y_by[i]

    counts <- .key_counts(x, y, x_col, y_col, rule)
    in_x <- counts$x > 0
    in_y <- counts$y > 0
    matched <- sum(in_x & in_y)

    column_analysis[[x_col]] <- list(
      x_column = x_col,
      y_column = y_col,
      x_unique = sum(in_x),
      y_unique = sum(in_y),
      matched = matched,
      x_only = sum(in_x & !in_y),
      y_only = sum(in_y & !in_x),
      match_rate = if (any(in_x)) matched / sum(in_x) else NA_real_
    )
  }

  # Identify the "problem" column (lowest match rate)
  match_rates <- vapply(column_analysis, function(ca) ca$match_rate, numeric(1))
  problem_col <- if (any(!is.na(match_rates))) {
    names(which.min(match_rates))
  } else {
    NULL
  }

  list(
    is_multicolumn = TRUE,
    column_analysis = column_analysis,
    problem_column = problem_col
  )
}
