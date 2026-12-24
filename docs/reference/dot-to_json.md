# Simple JSON serialization (no dependencies)

A vector of length one is written as a scalar and any other vector as an
array. Wrap a field in [`I()`](https://rdrr.io/r/base/AsIs.html) to
write it as an array at every length.

## Usage

``` r
.to_json(x)
```

## Arguments

- x:

  List to convert.

## Value

JSON string.
