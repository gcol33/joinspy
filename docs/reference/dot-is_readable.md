# Flag Strings That Can Be Read as Text

Pattern matching, case conversion and character counting fail on, or
alter, strings whose bytes are not valid in their declared encoding and
strings marked as `"bytes"`, which have no encoding.

## Usage

``` r
.is_readable(x)
```

## Arguments

- x:

  A character vector.

## Value

Logical vector, `TRUE` for readable strings and for `NA`.
