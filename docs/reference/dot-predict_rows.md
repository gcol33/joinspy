# Row Counts of Each Join Type From Per-Key Counts

Row Counts of Each Join Type From Per-Key Counts

## Usage

``` r
.predict_rows(counts)
```

## Arguments

- counts:

  Per-key row counts of both tables, from
  [`.key_counts()`](https://gillescolling.com/joinspy/reference/dot-key_counts.md).

## Value

A list with the row counts of the inner, left, right and full join.
