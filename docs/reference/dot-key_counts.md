# Count the rows per key in two tables

Count the rows per key in two tables

## Usage

``` r
.key_counts(x, y, x_by, y_by = x_by, rule = .key_rule())
```

## Arguments

- x:

  Left data frame.

- y:

  Right data frame, or `NULL` to index the keys of `x` alone.

- x_by:

  Key column name(s) in `x`.

- y_by:

  Key column name(s) in `y`.

- rule:

  Matching rule, see
  [`.key_rule()`](https://gillescolling.com/joinspy/reference/dot-key_rule.md).

## Value

A list with `index` (see
[`.key_index()`](https://gillescolling.com/joinspy/reference/dot-key_index.md)),
the per-key row counts `x` and `y`, and `x_unmatchable` /
`y_unmatchable`: the number of rows that cannot match and stay in an
outer join as unmatched rows.
