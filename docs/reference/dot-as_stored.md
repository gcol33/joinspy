# Key values as the numbers they are stored as

[`match()`](https://rdrr.io/r/base/match.html) compares dates and
durations through their printed form, which equates two dates that
differ by a fraction of a day. 'dplyr' and 'data.table' compare the
stored numbers. An `integer64` column keeps its class, since its stored
doubles are not the numbers they represent.

## Usage

``` r
.as_stored(xv, yv)
```

## Arguments

- xv:

  Key column from the left table.

- yv:

  Key column from the right table.

## Value

A list with the values to compare, `x` and `y`.
