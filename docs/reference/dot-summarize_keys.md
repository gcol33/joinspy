# Summarize Key Column

Creates a summary of a key column or composite key.

## Usage

``` r
.summarize_keys(data, by, rule = .key_rule())
```

## Arguments

- data:

  A data frame.

- by:

  Column name(s) to summarize.

- rule:

  Matching rule, see
  [`.key_rule()`](https://gillescolling.com/joinspy/reference/dot-key_rule.md).
  Keys that cannot match are left out of the unique and duplicate
  counts.

## Value

A list with summary statistics. `n_na` counts the rows with a missing
value in any key column.
