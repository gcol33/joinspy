# Detect Encoding Issues in Keys

Checks for encoding inconsistencies, invisible Unicode characters and
strings that are not valid in their declared encoding.

## Usage

``` r
.detect_encoding_issues(x)
```

## Arguments

- x:

  A character vector to check.

## Value

A list with:

- has_issues:

  Logical indicating if any encoding issue was found

- mixed_encoding:

  Logical if multiple encodings detected

- invisible_chars:

  Indices of values with invisible Unicode

- affected_values:

  Values with invisible Unicode

- invalid:

  Indices of values that are not valid in their encoding
