# Predict Row Counts for Different Join Types

Computes the number of rows that will result from different join types.

## Usage

``` r
.predict_row_counts(x, y, by, rule = .key_rule())
```

## Arguments

- x:

  A data frame (left table).

- y:

  A data frame (right table).

- by:

  Column names to join by.

- rule:

  Matching rule, see
  [`.key_rule()`](https://gillescolling.com/joinspy/reference/dot-key_rule.md).

## Value

A list with predicted row counts.
