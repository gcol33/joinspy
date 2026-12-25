# Key values as `merge()` compares them on several columns

[`merge()`](https://rdrr.io/r/base/merge.html) binds the key columns of
both tables with [`rbind()`](https://rdrr.io/r/base/cbind.html), which
gives them one class and time zone, and pastes the result.

## Usage

``` r
.as_pasted(xv, yv)
```

## Arguments

- xv:

  Key column from the left table.

- yv:

  Key column from the right table.

## Value

A list with the values to compare, `x` and `y`.
