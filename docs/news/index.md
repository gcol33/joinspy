# Changelog

## joinspy (development version)

### Bug fixes

- Predicted row counts now treat `NA` keys as the join does.
  [`merge()`](https://rdrr.io/r/base/merge.html), dplyr and data.table
  all match an `NA` key to `NA` keys in the other table by default;
  [`join_spy()`](https://gillescolling.com/joinspy/reference/join_spy.md)
  predicted the counts as if they never matched, and the wrappers then
  reported a result that differed from the expectation. Unique,
  duplicate and matched key counts,
  [`key_duplicates()`](https://gillescolling.com/joinspy/reference/key_duplicates.md),
  [`detect_cardinality()`](https://gillescolling.com/joinspy/reference/detect_cardinality.md),
  [`check_cartesian()`](https://gillescolling.com/joinspy/reference/check_cartesian.md),
  [`join_strict()`](https://gillescolling.com/joinspy/reference/join_strict.md)
  and
  [`join_explain()`](https://gillescolling.com/joinspy/reference/join_explain.md)
  follow the same rule. For composite keys, a missing component no
  longer makes the whole key missing: `("b", NA)` and `("c", NA)` are
  different keys.
- Numeric keys are compared exactly in the predictions. They were
  compared through their 15-significant-digit labels, so `0.1 + 0.2` and
  `0.3` counted as one key although no join matches them.
- Key strings that are not valid in their encoding no longer abort
  [`join_spy()`](https://gillescolling.com/joinspy/reference/join_spy.md),
  [`key_check()`](https://gillescolling.com/joinspy/reference/key_check.md)
  and
  [`join_repair()`](https://gillescolling.com/joinspy/reference/join_repair.md)
  with “invalid multibyte string”. They are reported as an
  `invalid_encoding` issue, and the other string checks run on the valid
  values. The same holds for strings marked as `"bytes"`, which
  [`join_repair()`](https://gillescolling.com/joinspy/reference/join_repair.md)
  rewrote as escaped text.
- The RStudio addin shows the report. “Run Diagnostics” left the output
  panel blank, because the printed report goes through cli and was not
  captured. The table selectors also keep their height instead of being
  overlapped by the column selector, and columns chosen for a previous
  pair of tables no longer carry over to tables that lack them.
- The per-column breakdown of composite keys counts `NA` as a key value,
  as the join does. A column with only missing keys on both sides was
  shown with a match rate of `NA%` although its keys match.
- The JSON log has the same field types for every report. `by` and
  `issue_types` were a string for one element and an array otherwise;
  `issue_types` is now always an array, and `by` is an object with the
  arrays `x` and `y`, so the left column of a key such as
  `c(id = "cid")` is recorded too. Code that reads `by` or `issue_types`
  from the log has to be adapted. The fields are listed in
  [`?log_report`](https://gillescolling.com/joinspy/reference/log_report.md).
- The JSON log escapes all control characters; only line breaks,
  carriage returns and tabs were escaped.
- Text logs and the title of the overlap plot show differently named
  join columns as `id = cid`, as the printed report does.
- The integer-versus-double precision check looks at the double column
  on either side; it only looked at the left one.

### Improvements

- [`join_spy()`](https://gillescolling.com/joinspy/reference/join_spy.md),
  [`key_check()`](https://gillescolling.com/joinspy/reference/key_check.md),
  [`join_explain()`](https://gillescolling.com/joinspy/reference/join_explain.md),
  [`detect_cardinality()`](https://gillescolling.com/joinspy/reference/detect_cardinality.md)
  and
  [`check_cartesian()`](https://gillescolling.com/joinspy/reference/check_cartesian.md)
  gain `na_matches = c("na", "never")` to diagnose a join that leaves
  missing keys unmatched. The report records the choice in `na_matches`.
- The `*_join_spy()` wrappers and
  [`join_strict()`](https://gillescolling.com/joinspy/reference/join_strict.md)
  read the arguments passed on to the join (`na_matches` for dplyr,
  `incomparables` for [`merge()`](https://rdrr.io/r/base/merge.html) and
  data.table) and the backend in use, so the report describes the join
  that runs. That includes key columns of different date, date-time or
  duration classes, which dplyr casts to a common type.

## joinspy 0.8.3

CRAN release: 2026-06-13

### Bug fixes

- Safe join wrappers no longer modify the caller’s `data.table`. When
  the right-hand side was a `data.table`, the key-column rename was
  applied in place; the input is now copied before renaming so the
  caller’s object is left untouched.

### Improvements

- [`join_explain()`](https://gillescolling.com/joinspy/reference/join_explain.md)
  infers the join type from row counts when `type` is not supplied, and
  remains robust when the type cannot be determined unambiguously.

### Documentation

- Expanded the vignettes with additional worked examples and guidance.

## joinspy 0.8.2

CRAN release: 2026-06-12

### Bug fixes

- Logged reports now record duplicate-key counts. Text and JSON logs
  previously left the count blank because the serializer read a mistyped
  field name ([\#1](https://github.com/gcol33/joinspy/issues/1)).
- Composite (multi-column) keys with a missing component are now treated
  as `NA`, matching how joins handle them. This corrects NA counts,
  duplicate detection, and row-count predictions for composite keys
  ([\#3](https://github.com/gcol33/joinspy/issues/3)).
- Predicted row counts no longer overflow to `NA` for very large joins;
  counts are kept as doubles
  ([\#4](https://github.com/gcol33/joinspy/issues/4)).
- `%||%` is imported from rlang, so the package works on R 4.1 through
  4.3 ([\#2](https://github.com/gcol33/joinspy/issues/2)).
- Report printing and
  [`key_check()`](https://gillescolling.com/joinspy/reference/key_check.md)
  treat issue text as data, so braces in column names or values are no
  longer interpreted by cli
  ([\#5](https://github.com/gcol33/joinspy/issues/5)).
- [`suggest_repairs()`](https://gillescolling.com/joinspy/reference/suggest_repairs.md)
  generates valid code for non-syntactic column names using `[[ ]]`
  indexing ([\#6](https://github.com/gcol33/joinspy/issues/6)).

### Internal

- Key resolution, composite-key construction, column checks, and
  cardinality classification now share single-source helpers
  ([\#7](https://github.com/gcol33/joinspy/issues/7)).
- Errors use cli for consistent, classed messages.
- JSON logging escapes backslashes and control characters.

------------------------------------------------------------------------

## joinspy 0.8.0

CRAN release: 2026-03-31

### Multi-Backend Join Support

- Join wrappers
  ([`left_join_spy()`](https://gillescolling.com/joinspy/reference/left_join_spy.md),
  [`join_strict()`](https://gillescolling.com/joinspy/reference/join_strict.md),
  etc.) now auto-detect input class and dispatch to the native join
  engine: tibble inputs use dplyr, data.table inputs use data.table,
  plain data.frames use base R
  [`merge()`](https://rdrr.io/r/base/merge.html)
- New `backend` parameter for explicit override (`"base"`, `"dplyr"`,
  `"data.table"`)
- Class preserved through the full diagnose-repair-join cycle
- Graceful fallback to base R with a warning if the detected backend
  package is not installed

### Documentation Overhaul

- README reframed around string-level key diagnostics (whitespace, case,
  encoding, typos) as the primary value proposition
- Three new vignettes: “Why Your Keys Don’t Match” (real-world
  scenarios), “Joins in Production” (pipelines, logging, guards),
  “Working with Backends” (tibble/data.table/base R)
- Existing vignettes (quickstart, common-issues) expanded from 850 to
  4,500+ prose words

### Testing

- 46 new backend tests covering auto-detection, explicit override, named
  `by` vectors, class preservation, and all three backends

------------------------------------------------------------------------

## joinspy 0.7.2

### Testing & Quality

- Improved test coverage from 65% to 94%
- Added comprehensive tests for all exported and internal functions
- Added `.covrignore` to exclude untestable Shiny addin from coverage
  calculation

------------------------------------------------------------------------

## joinspy 0.7.1

### API Simplification

- **Removed `plot_venn()`**: Use `plot(report, file = "...")` instead
- **Removed `plot_summary()`**: Use
  `summary(report, format = "markdown")` instead
- **Enhanced [`plot()`](https://rdrr.io/r/graphics/plot.default.html)**:
  Now accepts `file`, `width`, `height`, `colors` parameters
- **Enhanced [`summary()`](https://rdrr.io/r/base/summary.html)**: Now
  accepts `format` parameter (“data.frame”, “text”, “markdown”)

### CRAN Preparation

- Added `cph` role and ORCID to DESCRIPTION
- Added `Language: en-US` field
- Quoted proper nouns in documentation

------------------------------------------------------------------------

## joinspy 0.7.0

### Integration & Workflow

- **RStudio addin**:
  [`addin_join_inspector()`](https://gillescolling.com/joinspy/reference/addin_join_inspector.md)
  opens an interactive Shiny gadget for exploring join diagnostics
- **Logging & audit**:
  [`log_report()`](https://gillescolling.com/joinspy/reference/log_report.md)
  writes reports to file (text/JSON/RDS format)
- **Automatic logging**:
  [`set_log_file()`](https://gillescolling.com/joinspy/reference/set_log_file.md)
  /
  [`get_log_file()`](https://gillescolling.com/joinspy/reference/get_log_file.md)
  for session-wide logging configuration
- **Deferred access**:
  [`last_report()`](https://gillescolling.com/joinspy/reference/last_report.md)
  retrieves diagnostics after silent joins
- **Silent mode**: `.quiet = TRUE` parameter for all `*_join_spy()`
  wrappers

------------------------------------------------------------------------

## joinspy 0.6.0

### Advanced Join Patterns

- **[`check_cartesian()`](https://gillescolling.com/joinspy/reference/check_cartesian.md)**:
  Detect and warn about cross-join / Cartesian product explosions
- **[`detect_cardinality()`](https://gillescolling.com/joinspy/reference/detect_cardinality.md)**:
  Determine actual key relationship (1:1, 1:n, n:1, n:m)
- **[`analyze_join_chain()`](https://gillescolling.com/joinspy/reference/analyze_join_chain.md)**:
  Analyze cascading joins in multi-table workflows

------------------------------------------------------------------------

## joinspy 0.5.0

### Visualization

- **`plot_venn()`**: Venn diagram of key overlap with PNG/SVG/PDF export
- **`plot_summary()`**: Summary tables in text, markdown, or data.frame
  format
- **S3 integration**:
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) method for
  JoinReport objects

------------------------------------------------------------------------

## joinspy 0.4.0

### Performance & Scale

- **Sampling mode**: `join_spy(x, y, by, sample = 10000)` for large
  datasets
- **Memory estimation**: Predict join result size before execution
- **Reproducible sampling**: Optional `seed` parameter for consistent
  results

------------------------------------------------------------------------

## joinspy 0.3.0

### Auto-Repair

- **[`join_repair()`](https://gillescolling.com/joinspy/reference/join_repair.md)**:
  Automatically fix common key issues
  - Trim leading/trailing whitespace
  - Standardize case (to lower/upper)
  - Remove invisible characters
  - Convert empty strings to NA
- **[`suggest_repairs()`](https://gillescolling.com/joinspy/reference/suggest_repairs.md)**:
  Generate R code snippets to fix detected issues
- **Dry-run mode**: Preview changes without modifying data

------------------------------------------------------------------------

## joinspy 0.2.0

### Enhanced Detection

#### Type & Format Issues

- Type coercion warnings (character to factor, numeric-as-string to
  numeric)
- Factor level mismatches between tables
- Empty string vs NA distinction
- Numeric precision warnings for floating-point keys

#### Near-Match Detection

- Fuzzy match candidates (Levenshtein distance ≤ 2)
- Suggested matches for unmatched keys
- Configurable similarity threshold

#### Multi-Column Join Analysis

- Per-column breakdown for composite keys
- Problem column identification (lowest match rate)

------------------------------------------------------------------------

## joinspy 0.1.0

Initial release.

### Core Functions

- [`join_spy()`](https://gillescolling.com/joinspy/reference/join_spy.md) -
  Comprehensive pre-join diagnostic report
- [`key_check()`](https://gillescolling.com/joinspy/reference/key_check.md) -
  Quick key quality assessment
- [`key_duplicates()`](https://gillescolling.com/joinspy/reference/key_duplicates.md) -
  Find and locate duplicate keys
- [`join_explain()`](https://gillescolling.com/joinspy/reference/join_explain.md) -
  Explain row count changes post-join
- [`join_diff()`](https://gillescolling.com/joinspy/reference/join_diff.md) -
  Before/after state comparison
- [`join_strict()`](https://gillescolling.com/joinspy/reference/join_strict.md) -
  Join with cardinality enforcement
- [`left_join_spy()`](https://gillescolling.com/joinspy/reference/left_join_spy.md),
  [`right_join_spy()`](https://gillescolling.com/joinspy/reference/right_join_spy.md),
  [`inner_join_spy()`](https://gillescolling.com/joinspy/reference/inner_join_spy.md),
  [`full_join_spy()`](https://gillescolling.com/joinspy/reference/full_join_spy.md) -
  Join wrappers with diagnostics

### Issue Detection

- Duplicate key detection with row locations
- Whitespace detection (leading/trailing spaces)
- Case mismatch detection
- Encoding issue detection (UTF-8 vs Latin-1, invisible Unicode)
- NA key detection
- Cardinality analysis (1:1, 1:n, n:1, n:m)

### S3 Methods

- [`print()`](https://rdrr.io/r/base/print.html),
  [`summary()`](https://rdrr.io/r/base/summary.html),
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) methods for
  JoinReport objects

### Documentation

- Getting started vignette
- Common issues troubleshooting guide
