# Number the distinct values of one key column across two tables

Values are compared as [`match()`](https://rdrr.io/r/base/match.html)
compares them: doubles exactly, `NA` equal to `NA`, `NaN` equal to
`NaN`, and values of different types after the usual coercion.

## Usage

``` r
.joint_ids(xv, yv, as_text = FALSE)
```

## Arguments

- xv:

  Key column from the left table.

- yv:

  Key column from the right table.

- as_text:

  Compare the character form of the values, taken after coercing both
  columns to a common type, with `NA` as the string `"NA"`.

## Value

A list with integer vectors `x` and `y`: equal values share an id.
