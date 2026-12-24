addin_env <- function() {
  env <- new.env()
  env$orders <- data.frame(id = c("A", "B "), v = 1:2)
  env$customers <- data.frame(id = c("A", "B"), w = 1:2)
  env$other <- data.frame(z = 1:2)
  env$not_a_table <- 1:3
  env
}

test_that("addin offers the data frames of the environment", {
  expect_setequal(
    joinspy:::.addin_data_frames(addin_env()),
    c("orders", "customers", "other")
  )
})

test_that("addin report text carries the printed report", {
  env <- addin_env()
  report <- join_spy(env$orders, env$customers, by = "id")
  expect_silent(text <- joinspy:::.report_as_printed(report))
  expect_match(text, "Join Diagnostic Report", fixed = TRUE)
  expect_match(text, "leading/trailing whitespace", fixed = TRUE)
  expect_match(text, "left_join: 2", fixed = TRUE)

  old <- options(cli.num_colors = 256L)
  on.exit(options(old))
  expect_false(cli::ansi_has_any(joinspy:::.report_as_printed(report)))
})

test_that("addin server runs the diagnostics on the selected tables", {
  skip_if_not_installed("shiny")

  shiny::testServer(joinspy:::.addin_server(addin_env()), {
    session$setInputs(left_df = "orders", right_df = "customers")
    expect_match(output$by_selector$html, "Join Column", fixed = TRUE)

    session$setInputs(by_cols = "id", run = 1)
    expect_match(output$report, "Keys in both: 1", fixed = TRUE)

    session$setInputs(right_df = "other")
    expect_match(output$by_selector$html, "No common columns", fixed = TRUE)
    session$setInputs(run = 2)
    expect_match(output$report, "Please select", fixed = TRUE)
  })
})

test_that("addin page holds the inputs the server reads", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("miniUI")

  html <- as.character(joinspy:::.addin_ui(c("orders", "customers")))
  for (id in c("left_df", "right_df", "by_selector", "run", "report", "done")) {
    expect_match(html, sprintf('id="%s"', id), fixed = TRUE)
  }
})
