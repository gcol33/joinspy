# Convert JoinReport to list for serialization

Fields that hold a set of names are marked with
[`I()`](https://rdrr.io/r/base/AsIs.html), so that they are JSON arrays
whatever their length.

## Usage

``` r
.report_to_list(report, timestamp = TRUE)
```

## Arguments

- report:

  A JoinReport object.

- timestamp:

  Include timestamp.

## Value

List representation.
