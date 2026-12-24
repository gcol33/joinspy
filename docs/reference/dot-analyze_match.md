# Analyze Match Between Two Key Sets

Compares keys from two tables to determine overlap.

## Usage

``` r
.analyze_match(counts, x_keys, y_keys)
```

## Arguments

- counts:

  Per-key row counts of both tables, from
  [`.key_counts()`](https://gillescolling.com/joinspy/reference/dot-key_counts.md).

- x_keys:

  Key value per row of the left table, from
  [`.make_key()`](https://gillescolling.com/joinspy/reference/dot-make_key.md).

- y_keys:

  Key value per row of the right table.

## Value

A list with match analysis.
