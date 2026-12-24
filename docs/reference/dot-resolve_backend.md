# Resolve the join backend

Resolve the join backend

## Usage

``` r
.resolve_backend(x, y, backend = NULL)
```

## Arguments

- x:

  Left data frame.

- y:

  Right data frame.

- backend:

  Character or NULL. If NULL, auto-detects from input class.

## Value

Character: "data.table", "dplyr", or "base".
