# Comprehensive Pre-Join Diagnostic Report

Analyzes two data frames before joining to detect potential issues and
predict the outcome. Returns a detailed report of key quality, match
rates, and detected problems.

## Usage

``` r
join_spy(x, y, by, sample = NULL, ..., na_matches = c("na", "never"))
```

## Arguments

- x:

  A data frame (left table in the join).

- y:

  A data frame (right table in the join).

- by:

  A character vector of column names to join by, or a named character
  vector for joins where column names differ (e.g.,
  `c("id" = "customer_id")`).

- sample:

  Integer or NULL. If provided, randomly sample this many rows from each
  table for faster diagnostics on large datasets. Default NULL (analyze
  all rows).

- ...:

  Reserved for future use.

- na_matches:

  How missing keys are treated by the join being diagnosed. `"na"`
  (default) matches an `NA` key to `NA` keys in the other table, as
  [`merge()`](https://rdrr.io/r/base/merge.html), 'dplyr' joins and
  'data.table' joins do by default. `"never"` treats a key with a
  missing value in any column as unmatchable, as `na_matches = "never"`
  does in 'dplyr' and `incomparables = NA` in
  [`merge()`](https://rdrr.io/r/base/merge.html).

## Value

A `JoinReport` object with the following components:

- x_summary:

  Summary statistics for keys in the left table

- y_summary:

  Summary statistics for keys in the right table

- match_analysis:

  Details of which keys will/won't match

- issues:

  List of detected problems (duplicates, whitespace, etc.)

- expected_rows:

  Predicted row counts for each join type

- na_matches:

  The treatment of missing keys the report assumes

- memory_estimate:

  Heuristic estimate of the result size for each join type, as
  human-readable strings

## Details

This function detects the following common join issues:

- **Duplicate keys**: Keys appearing multiple times, which cause row
  multiplication during joins

- **Whitespace**: Leading or trailing spaces that prevent matches

- **Case mismatches**: Keys that differ only by case (e.g., "ABC" vs
  "abc")

- **Encoding issues**: Different character encodings or invisible
  Unicode characters

- **NA values**: Missing values in key columns

Keys are compared the way joins compare them: numbers exactly, and with
`na_matches = "na"` a missing key is a key like any other, so it counts
towards the unique, duplicate and matched keys and towards the expected
row counts.

## See also

[`key_check()`](https://gillescolling.com/joinspy/reference/key_check.md),
[`join_explain()`](https://gillescolling.com/joinspy/reference/join_explain.md),
[`join_strict()`](https://gillescolling.com/joinspy/reference/join_strict.md)

## Examples

``` r
# Create sample data with issues
orders <- data.frame(
  order_id = 1:5,
  customer_id = c("A", "B", "B", "C", "D ")
)
customers <- data.frame(
  customer_id = c("A", "B", "C", "E"),
  name = c("Alice", "Bob", "Carol", "Eve")
)

# Get diagnostic report
join_spy(orders, customers, by = "customer_id")
```
