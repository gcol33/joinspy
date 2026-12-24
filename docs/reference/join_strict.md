# Strict Join with Cardinality Enforcement

Performs a join operation that fails if the specified cardinality
constraint is violated. Use this to catch unexpected many-to-many
relationships early.

## Usage

``` r
join_strict(
  x,
  y,
  by,
  type = c("left", "right", "inner", "full"),
  expect = c("1:1", "1:n", "1:many", "n:1", "many:1", "n:m", "many:many"),
  backend = NULL,
  ...
)
```

## Arguments

- x:

  A data frame (left table).

- y:

  A data frame (right table).

- by:

  A character vector of column names to join by.

- type:

  Character. The type of join to perform. One of `"left"` (default),
  `"right"`, `"inner"`, `"full"`.

- expect:

  Character. The expected cardinality relationship. One of:

  "1:1"

  :   Each key in x matches at most one key in y, and vice versa

  "1:n" or "1:many"

  :   Each key in x can match multiple keys in y, but each key in y
      matches at most one key in x

  "n:1" or "many:1"

  :   Each key in y can match multiple keys in x, but each key in x
      matches at most one key in y

  "n:m" or "many:many"

  :   No cardinality constraints (allows all relationships)

- backend:

  Character or `NULL`. The join backend to use. If `NULL` (default),
  auto-detects from input class. See
  [`left_join_spy()`](https://gillescolling.com/joinspy/reference/left_join_spy.md)
  for details.

- ...:

  Additional arguments passed to the underlying join function.

## Value

The joined data frame if the cardinality constraint is satisfied. Throws
an error if the constraint is violated.

## Details

Duplicates are counted the way the join will match keys. Missing keys
match each other by default, so two rows with an `NA` key are
duplicates; they are left out when the join is told not to match them
(`na_matches = "never"` for 'dplyr', `incomparables = NA` for
[`merge()`](https://rdrr.io/r/base/merge.html) and 'data.table').

## See also

[`join_spy()`](https://gillescolling.com/joinspy/reference/join_spy.md),
[`left_join_spy()`](https://gillescolling.com/joinspy/reference/left_join_spy.md)

## Examples

``` r
orders <- data.frame(id = 1:3, product = c("A", "B", "C"))
customers <- data.frame(id = 1:3, name = c("Alice", "Bob", "Carol"))

# This succeeds (1:1 relationship)
join_strict(orders, customers, by = "id", expect = "1:1")

# This fails if customers had duplicate ids (wrapped in try to show error)
customers_dup <- data.frame(id = c(1, 1, 2), name = c("A1", "A2", "B"))
try(join_strict(orders, customers_dup, by = "id", expect = "1:1"))
```
