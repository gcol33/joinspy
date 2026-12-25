# Key values as 'dplyr' compares them

Columns of different classes are cast to their common type, for example
a date to a date-time or durations to one unit. Columns without a common
type are left as they are; the join itself raises the error.

## Usage

``` r
.as_common_type(xv, yv)
```

## Arguments

- xv:

  Key column from the left table.

- yv:

  Key column from the right table.

## Value

A list with the values to compare, `x` and `y`.
