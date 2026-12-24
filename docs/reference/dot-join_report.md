# Build a Join Report Under a Matching Rule

Build a Join Report Under a Matching Rule

## Usage

``` r
.join_report(x, y, by, sample = NULL, rule = .key_rule())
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

- rule:

  Matching rule, see
  [`.key_rule()`](https://gillescolling.com/joinspy/reference/dot-key_rule.md).

## Value

A `JoinReport` object.
