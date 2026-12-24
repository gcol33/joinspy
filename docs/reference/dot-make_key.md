# Build a single vector of key values from one or more columns

A single key column is returned as it is. For composite keys the
components are pasted with a unit separator. The result names and
displays keys; keys are compared through
[`.key_index()`](https://gillescolling.com/joinspy/reference/dot-key_index.md).

## Usage

``` r
.make_key(data, cols)
```

## Arguments

- data:

  Data frame.

- cols:

  Column name(s) forming the key.

## Value

A vector with one key value per row.
