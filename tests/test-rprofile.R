# The .Rprofile must stop R outside UTF-8, because a render there writes broken
# text such as <U+00E3> into the charts and into _freeze/ without any error.

library(testthat)

run_r <- function(code, locale = "en_US.UTF-8") {
  withr::with_dir(here::here(), {
    suppressWarnings(system2(
      "Rscript",
      c("-e", shQuote(code)),
      env = paste0("LC_ALL=", locale),
      stdout = TRUE,
      stderr = FALSE
    ))
  })
}

test_that("R stops without a UTF-8 locale", {
  expect_false(is.null(attr(run_r("invisible(1)", "C"), "status")))
})

test_that("R starts with a UTF-8 locale", {
  expect_null(attr(run_r("invisible(1)"), "status"))
})

test_that("deprecated calls stop the render", {
  out <- run_r("dplyr::case_match(1, 1 ~ 2)")
  expect_false(is.null(attr(out, "status")))
})

# A theme set here would change charts without appearing in the lesson's code.
test_that("the chart a reader gets is the chart the lesson shows", {
  code <- "cat(identical(ggplot2::get_theme(), ggplot2::theme_gray()))"
  expect_equal(tail(run_r(code), 1), "TRUE")
})
