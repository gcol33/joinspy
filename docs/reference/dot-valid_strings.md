# Blank Out Strings That Are Invalid in Their Encoding

The string checks run on the readable values, see
[`.is_readable()`](https://gillescolling.com/joinspy/reference/dot-is_readable.md);
the others are reported by
[`.detect_encoding_issues()`](https://gillescolling.com/joinspy/reference/dot-detect_encoding_issues.md).

## Usage

``` r
.valid_strings(x)
```

## Arguments

- x:

  A character vector.

## Value

`x` with invalid strings replaced by `NA`.
