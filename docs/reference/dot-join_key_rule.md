# Key-matching rule of a join as the backend will run it

Translates the arguments forwarded to the join function into the rule
the diagnostics use, so that the report describes the join that is
performed. 'dplyr' takes `na_matches`.
[`merge()`](https://rdrr.io/r/base/merge.html) takes `incomparables`, a
set of values that never match; 'data.table' removes rows holding such
values from both tables. For
[`merge()`](https://rdrr.io/r/base/merge.html), `incomparables = FALSE`
means that all values can be matched, see
[`match()`](https://rdrr.io/r/base/match.html). The values compared are
given by
[`.as_pasted()`](https://gillescolling.com/joinspy/reference/dot-as_pasted.md)
for [`merge()`](https://rdrr.io/r/base/merge.html) on several columns,
[`.as_common_type()`](https://gillescolling.com/joinspy/reference/dot-as_common_type.md)
for 'dplyr' and
[`.as_stored()`](https://gillescolling.com/joinspy/reference/dot-as_stored.md)
for 'data.table'.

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
