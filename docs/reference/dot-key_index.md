# Index the join keys of two tables

Gives every distinct key (a combination of values over all key columns)
an integer id shared by both tables. Rows that cannot match under `rule`
get `NA`.

## Usage

``` r
.key_index(x, y, x_by, y_by = x_by, rule = .key_rule())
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

A list with integer id vectors `x` and `y` (one element per row) and
`n`, the number of distinct keys.
