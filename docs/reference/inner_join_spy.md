# Inner Join with Diagnostics

Performs an inner join and automatically prints diagnostic information.

## Usage

``` r
inner_join_spy(x, y, by, verbose = TRUE, .quiet = FALSE, backend = NULL, ...)
```

## Arguments

- x:

  A data frame (left table).

- y:

  A data frame (right table).

- by:

  A character vector of column names to join by.

- verbose:

  Logical. If `TRUE` (default), prints diagnostic summary.

- .quiet:

  Logical. If `TRUE`, suppresses all output (overrides `verbose`).
  Useful for silent pipeline operations. Use
  [`last_report()`](https://gillescolling.com/joinspy/reference/last_report.md)
  to access the diagnostics afterward.

- backend:

  Character or `NULL`. The join backend to use. If `NULL` (default),
  auto-detects from input class: `data.table` inputs use data.table,
  tibble inputs use dplyr, otherwise base R
  [`merge()`](https://rdrr.io/r/base/merge.html). Explicit values:
  `"base"`, `"dplyr"`, `"data.table"`.

- ...:

  Additional arguments passed to the underlying join function. Arguments
  that change which keys match (`na_matches` for 'dplyr',
  `incomparables` for [`merge()`](https://rdrr.io/r/base/merge.html) and
  'data.table') are taken into account by the diagnostic report.

## Value

The joined data frame with a `"join_report"` attribute.

## See also

[`left_join_spy()`](https://gillescolling.com/joinspy/reference/left_join_spy.md),
[`join_spy()`](https://gillescolling.com/joinspy/reference/join_spy.md),
[`last_report()`](https://gillescolling.com/joinspy/reference/last_report.md)
