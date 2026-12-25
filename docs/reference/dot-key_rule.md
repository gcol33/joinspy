# Rule for which key values can match in a join

By default every value matches its equal in the other table, `NA`
included: [`merge()`](https://rdrr.io/r/base/merge.html), 'dplyr' joins
and 'data.table' joins all pair an `NA` key with an `NA` key unless told
otherwise.

## Usage

``` r
.key_rule(na_matches = "na")
```

## Arguments

- na_matches:

  `"na"` (default) lets missing keys match each other; `"never"` makes a
  row with a missing value (`NA` or `NaN`) in any key column
  unmatchable, as `na_matches = "never"` does in 'dplyr'.

## Value

A list with elements `na_matches`, `unmatchable` (`NULL`, or a function
flagging the values of a key column that never match), `drop` (whether
rows with unmatchable keys are removed from the result instead of being
kept as unmatched rows) and `comparable` (`NULL`, or a function of the
left and right key column returning a list `x`, `y` with the values the
join compares).
