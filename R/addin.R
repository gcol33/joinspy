# =============================================================================
# Phase 7: 'RStudio' Addin
# =============================================================================

#' 'RStudio' Addin: Join Inspector
#'
#' Opens an interactive dialog to explore join diagnostics between two
#' data frames in the current R environment.
#'
#' @return Called for side effects (opens Shiny gadget).
#'
#' @keywords internal
addin_join_inspector <- function() {
  if (!requireNamespace("shiny", quietly = TRUE)) {
    cli_abort("The {.pkg shiny} package is required for this addin. Install it with {.code install.packages(\"shiny\")}.")
  }
  if (!requireNamespace("miniUI", quietly = TRUE)) {
    cli_abort("The {.pkg miniUI} package is required for this addin. Install it with {.code install.packages(\"miniUI\")}.")
  }

  env <- globalenv()
  df_names <- .addin_data_frames(env)
  if (length(df_names) < 2) {
    cli_abort("Need at least 2 data frames in the global environment.")
  }

  viewer <- shiny::dialogViewer("Join Inspector", width = 700, height = 600)
  shiny::runGadget(.addin_ui(df_names), .addin_server(env), viewer = viewer)
}

#' Names of the Data Frames in an Environment
#'
#' @param env Environment to search.
#' @return Character vector of object names.
#' @keywords internal
.addin_data_frames <- function(env) {
  obj_names <- ls(envir = env)
  obj_names[vapply(obj_names, function(n) {
    is.data.frame(get(n, envir = env))
  }, logical(1))]
}

#' User Interface of the Join Inspector
#'
#' @param df_names Names of the data frames offered for selection, at least two.
#' @return A 'miniUI' page.
#' @keywords internal
.addin_ui <- function(df_names) {
  miniUI::miniPage(
    miniUI::gadgetTitleBar("Join Inspector"),
    miniUI::miniContentPanel(
      shiny::fillCol(
        flex = c(NA, NA, NA, 1),
        shiny::fillRow(
          flex = c(1, 1),
          height = "75px",
          shiny::selectInput("left_df", "Left Table (x)",
                             choices = df_names,
                             selected = df_names[1]),
          shiny::selectInput("right_df", "Right Table (y)",
                             choices = df_names,
                             selected = df_names[2])
        ),
        shiny::uiOutput("by_selector"),
        shiny::actionButton("run", "Run Diagnostics",
                            class = "btn-primary",
                            style = "margin: 10px 0;"),
        shiny::verbatimTextOutput("report")
      )
    )
  )
}

#' Server Function of the Join Inspector
#'
#' @param env Environment holding the data frames.
#' @return A Shiny server function.
#' @keywords internal
.addin_server <- function(env) {
  function(input, output, session) {
    tables <- shiny::reactive({
      shiny::req(input$left_df, input$right_df)
      list(
        x = get(input$left_df, envir = env),
        y = get(input$right_df, envir = env)
      )
    })
    common_cols <- shiny::reactive(intersect(names(tables()$x), names(tables()$y)))

    # Dynamic column selector based on selected data frames
    output$by_selector <- shiny::renderUI({
      if (length(common_cols()) == 0) {
        shiny::helpText("No common columns found between tables")
      } else {
        shiny::selectInput("by_cols", "Join Column(s)",
                           choices = common_cols(),
                           selected = common_cols()[1],
                           multiple = TRUE)
      }
    })

    # Run diagnostics
    report_text <- shiny::eventReactive(input$run, {
      # An input keeps its last value after its control is removed, so columns
      # chosen for a previous pair of tables can still be present
      by_cols <- intersect(input$by_cols, common_cols())
      if (length(by_cols) == 0) {
        return("Please select tables and join columns")
      }
      .report_as_printed(join_spy(tables()$x, tables()$y, by = by_cols))
    })

    output$report <- shiny::renderText({
      report_text()
    })

    # Handle done button
    shiny::observeEvent(input$done, {
      shiny::stopApp()
    })
  }
}

#' Printed Form of a Join Report as Plain Text
#'
#' `print()` writes the report through 'cli', which signals conditions instead
#' of writing to standard output, and separates sections with [cat()]. The
#' 'cli' lines are collected and the separators discarded, since the section
#' headings bring their own spacing.
#'
#' @param report A `JoinReport` object.
#' @return A single string without terminal styling.
#' @keywords internal
.report_as_printed <- function(report) {
  utils::capture.output(lines <- cli::cli_fmt(print(report)))
  paste(cli::ansi_strip(lines), collapse = "\n")
}
