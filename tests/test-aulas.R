# Run with: Rscript -e 'testthat::test_file("tests/test-aulas.R")'

library(testthat)

source(here::here("tests", "aulas.R"))

# A minimal lesson that passes every rule. Tests break one thing at a time.
lesson <- function(
  front = NULL,
  body = NULL,
  code = "dplyr::filter_out(cidades, uf == 'SP')"
) {
  defaults <- list(
    title = "Filtrar linhas",
    description = "Escolha linhas de uma tabela.",
    image = "capa.png",
    order = 6
  )
  front <- utils::modifyList(defaults, as.list(front))
  return(c(
    "---",
    strsplit(yaml::as.yaml(front), "\n")[[1]],
    "---",
    "",
    body,
    "```{r}",
    code,
    "```"
  ))
}

# Writes the lesson in a folder that has its cover image, then checks it.
rules_in <- function(lines, root = withr::local_tempdir()) {
  folder <- file.path(root, "tutorials", "dados", "filtrar-linhas")
  dir.create(folder, recursive = TRUE, showWarnings = FALSE)
  file.create(file.path(folder, "capa.png"))
  path <- file.path(folder, "index.qmd")
  writeLines(lines, path)
  return(check_lesson(path, root)$rule)
}

test_that("a complete lesson has no findings", {
  expect_length(rules_in(lesson()), 0)
})

test_that("idiom rules from the book also apply", {
  expect_match(rules_in(lesson(code = "x %>% mean()")), "|>", fixed = TRUE)
})

test_that("the line number points to the file, not to the chunk", {
  root <- withr::local_tempdir()
  path <- file.path(root, "index.qmd")
  lines <- lesson(body = c("Texto.", ""), code = c("1", "x %>% mean()"))
  writeLines(lines, path)
  found <- check_lesson(path, root)
  expect_equal(
    found$line[grepl("%>%", found$rule)],
    which(lines == "x %>% mean()")
  )
})

# Front matter -----------------------------------------------------------------

test_that("each required field is reported by name", {
  for (field in c("title", "description", "image", "order")) {
    front <- setNames(list(NULL), field)
    lines <- lesson()
    lines <- lines[!startsWith(lines, paste0(field, ":"))]
    expect_match(rules_in(lines), field, info = field)
  }
})

test_that("a cover image that does not exist is reported", {
  expect_match(rules_in(lesson(front = list(image = "outra.png"))), "outra.png")
})

test_that("an image path from the site root is resolved from the root", {
  root <- withr::local_tempdir()
  dir.create(file.path(root, "static"))
  file.create(file.path(root, "static", "capa.png"))
  lines <- lesson(front = list(image = "/static/capa.png"))
  expect_length(rules_in(lines, root), 0)
})

test_that("a file without front matter is reported, not skipped", {
  expect_true(any(grepl("title", rules_in(c("Texto", "sem front matter")))))
})

# Exceptions -------------------------------------------------------------------

test_that("a lesson can allow an idiom it teaches", {
  code <- "dplyr::summarise(dplyr::group_by(x, uf), n = 1)"
  expect_match(rules_in(lesson(code = code)), "group_by")
  allowed <- lesson(front = list(excecoes = list("group_by()")), code = code)
  expect_length(rules_in(allowed), 0)
})

test_that("an exception covers only the idiom it names", {
  code <- c("x %>% mean()", "data.frame(a = 1)")
  lines <- lesson(front = list(excecoes = list("data.frame()")), code = code)
  expect_match(rules_in(lines), "%>%", fixed = TRUE)
})

test_that("an exception that matches nothing is reported", {
  lines <- lesson(front = list(excecoes = list("data.frame()")))
  expect_match(rules_in(lines), "sem uso")
})

# Links and paths --------------------------------------------------------------

test_that("links to the old blog are reported in prose and in code", {
  link <- "Veja [o post](https://restateinsight.com/posts/x/)."
  expect_match(rules_in(lesson(body = link)), "restateinsight")
  raw <- "https://github.com/viniciusoike/restateinsight/raw/main/x.csv"
  code <- c("#| eval: false", sprintf("readr::read_csv('%s')", raw))
  expect_match(rules_in(lesson(code = code)), "restateinsight")
})

test_that("absolute paths are reported in code", {
  code <- "readr::read_csv('/Users/alguem/dados.csv')"
  expect_match(rules_in(lesson(code = code)), "absoluto")
  expect_match(rules_in(lesson(code = "readRDS('~/dados.rds')")), "absoluto")
})

test_that("an Academy data address needs a file in dados/", {
  root <- withr::local_tempdir()
  url <- "https://academy.ekio.io/dados/cidades.csv"
  code <- c("#| eval: false", sprintf("readr::read_csv('%s')", url))
  expect_match(rules_in(lesson(code = code), root), "dados/cidades.csv")
  dir.create(file.path(root, "dados"))
  file.create(file.path(root, "dados", "cidades.csv"))
  expect_length(rules_in(lesson(code = code), root), 0)
})

# Packages ---------------------------------------------------------------------

test_that("packages we left behind are reported however they are loaded", {
  expect_match(rules_in(lesson(code = "library(astsa)")), "astsa")
  expect_match(rules_in(lesson(code = "library('astsa')")), "astsa")
  expect_match(rules_in(lesson(code = "dynlm::dynlm(y ~ x)")), "dynlm")
  expect_match(
    rules_in(lesson(code = "import::from(stargazer, stargazer)")),
    "stargazer"
  )
})

test_that("the advice names the replacement", {
  expect_match(rules_in(lesson(code = "library(httr)")), "httr2")
})

test_that("a package whose name only starts like a blocked one is fine", {
  expect_length(rules_in(lesson(code = "library(httr2)")), 0)
})

test_that("the tidyverse meta-package is reported", {
  expect_match(rules_in(lesson(code = "library(tidyverse)")), "dplyr")
})

# Files to check ---------------------------------------------------------------

test_that("partials and output folders are not lessons", {
  root <- withr::local_tempdir()
  for (path in c("a/index.qmd", "a/_modelo.qmd", "_site/index.qmd")) {
    dir.create(dirname(file.path(root, path)), FALSE, recursive = TRUE)
    file.create(file.path(root, path))
  }
  expect_equal(basename(dirname(list_lessons(root))), "a")
  expect_length(list_lessons(root), 1)
})

test_that("a folder that does not exist is an error", {
  expect_error(list_lessons("pasta-que-nao-existe"), "pasta-que-nao-existe")
})

# Script -----------------------------------------------------------------------

checker_status <- function(folder) {
  withr::with_dir(here::here(), {
    system2(
      "Rscript",
      c("tests/checar-aulas.R", folder),
      env = "LC_ALL=en_US.UTF-8",
      stdout = FALSE,
      stderr = FALSE
    )
  })
}

test_that("the script fails on an old lesson and passes on a current one", {
  folder <- withr::local_tempdir()
  path <- file.path(folder, "index.qmd")
  file.create(file.path(folder, "capa.png"))
  writeLines(lesson(code = "x %>% mean()"), path)
  expect_equal(checker_status(folder), 1)
  writeLines(lesson(), path)
  expect_equal(checker_status(folder), 0)
})
