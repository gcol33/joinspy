# Flag rows by a property of their key values

A row is flagged when any of its key components is; by default, when the
key has a missing component.

## Usage

``` r
.key_flag_rows(cols, flag = is.na)
```

## Arguments

- cols:

  List of key columns, as returned by
  [`.key_columns()`](https://gillescolling.com/joinspy/reference/dot-key_columns.md).

- flag:

  Function returning a logical vector for one key column.

## Value

Logical vector with one element per row.
