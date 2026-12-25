# Number the distinct values of one key column across two tables

Values are compared as [`match()`](https://rdrr.io/r/base/match.html)
compares them: doubles exactly, `NA` equal to `NA`, `NaN` equal to
`NaN`, and values of different types after the usual coercion.

## Usage

``` r
.joint_ids(xv, yv, comparable = NULL)
```

## Arguments

- xv:

  Key column from the left table.

- yv:

  Key column from the right table.

- comparable:

  `NULL`, or a function that turns the two columns into the values to
  compare, see
  [`.key_rule()`](https://gillescolling.com/joinspy/reference/dot-key_rule.md).

## Value

A list with integer vectors `x` and `y`: equal values share an id.
