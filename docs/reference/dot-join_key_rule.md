# Key-matching rule of a join as the backend will run it

Translates the arguments forwarded to the join function into the rule
the diagnostics use, so that the report describes the join that is
performed. 'dplyr' takes `na_matches`.
[`merge()`](https://rdrr.io/r/base/merge.html) takes `incomparables`, a
set of values that never match; 'data.table' removes rows holding such
values from both tables. [`merge()`](https://rdrr.io/r/base/merge.html)
on several columns compares the pasted character form of the key values.

## Usage

``` r
.join_key_rule(backend, by, args = list())
```

## Arguments

- backend:

  Resolved backend: `"base"`, `"dplyr"` or `"data.table"`.

- by:

  Join columns.

- args:

  List of the extra arguments passed to the join function.

## Value

A rule as returned by
[`.key_rule()`](https://gillescolling.com/joinspy/reference/dot-key_rule.md).
