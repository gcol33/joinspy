# Blank Out Strings That Are Invalid in Their Encoding

Pattern matching, case conversion and character counting fail on strings
whose bytes are not valid in their declared encoding. The string checks
run on the remaining values; invalid ones are reported by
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
