# Extract key columns as plain vectors

Factors are returned as character, since joins match factor keys on
their labels.

## Usage

``` r
.key_columns(data, cols)
```

## Arguments

- data:

  Data frame.

- cols:

  Column name(s) forming the key.

## Value

An unnamed list with one vector per key column.
