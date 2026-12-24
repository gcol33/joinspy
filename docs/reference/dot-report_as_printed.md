# Printed Form of a Join Report as Plain Text

[`print()`](https://rdrr.io/r/base/print.html) writes the report through
'cli', which signals conditions instead of writing to standard output,
and separates sections with [`cat()`](https://rdrr.io/r/base/cat.html).
The 'cli' lines are collected and the separators discarded, since the
section headings bring their own spacing.

## Usage

``` r
.report_as_printed(report)
```

## Arguments

- report:

  A `JoinReport` object.

## Value

A single string without terminal styling.
