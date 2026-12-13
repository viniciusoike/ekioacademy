# Checks for the Academy's lessons. The code idioms come from idiomas.R, which is
# a copy of the same file in viniciusoike/livro-ggplot2: change it there first,
# then copy it here. Rules that only the Academy needs live in this file.

source(here::here("tests", "idiomas.R"))

import::from(purrr, map_lgl)
import::from(yaml, yaml.load)

# Rules ------------------------------------------------------------------------

.required_fields <- c("title", "description", "image", "order")

# Niche or abandoned packages, and what the lessons use instead.
.blocked_packages <- c(
  astsa = "feasts e ggtime",
  dynlm = "lm() com lag() ou fable",
  seastests = "feasts",
  mFilter = "trendseries",
  RcppRoll = "slider",
  TTR = "trendseries",
  tseries = "feasts ou urca",
  optimx = "optim() ou maxLik",
  stargazer = "modelsummary",
  kableExtra = "gt",
  OECD = "uma cópia dos dados da fonte",
  maddison = "uma cópia dos dados da fonte",
  pwt10 = "uma cópia dos dados da fonte",
  MetBrewer = "as paletas do ggplot2",
  areal = "sf::st_interpolate_aw()",
  ggbump = "ggplot2",
  ggradar = "ggplot2",
  tabulizer = "pdftools",
  wpp2024 = "uma cópia dos dados da fonte",
  httr = "httr2",
  raster = "terra",
  sp = "sf",
  showtext = "systemfonts e ragg",
  magrittr = "|>",
  tidyverse = "dplyr, tidyr e os outros pacotes, um a um"
)

.load_funs <- c("library", "require", "requireNamespace", "from")
.old_site <- "restateinsight\\.com|viniciusoike/restateinsight"
.absolute_path <- "^[\"'](/Users/|/home/|~/|[A-Za-z]:[/\\\\])"
.data_url <- "https://academy\\.ekio\\.io/(dados/[^\"'\\s)]+)"

# Page -------------------------------------------------------------------------

# The front matter as a list, empty when the file has none.
read_front_matter <- function(lines) {
  fences <- which(str_detect(lines, "^---\\s*$"))
  if (length(fences) < 2 || fences[[1]] != 1) {
    return(list())
  }
  yaml <- str_flatten(lines[seq(2, fences[[2]] - 1)], "\n")
  return(as.list(yaml.load(yaml)))
}

check_front_matter <- function(front, path, root) {
  missing <- setdiff(.required_fields, names(front))
  rules <- as.character(str_glue("front matter sem {missing}:"))
  if (!is.null(front$image)) {
    from_root <- str_starts(front$image, "/")
    folder <- if (from_root) root else dirname(path)
    if (!file.exists(file.path(folder, front$image))) {
      rules <- c(rules, str_glue("imagem não existe: {front$image}"))
    }
  }
  return(tibble(line = rep(1L, length(rules)), rule = as.character(rules)))
}

check_links <- function(lines, root) {
  old <- which(str_detect(lines, .old_site))
  data <- str_match(lines, .data_url)[, 2]
  lost <- which(!is.na(data) & !file.exists(file.path(root, data)))
  return(bind_rows(
    tibble(line = old, rule = rep("link para o restateinsight", length(old))),
    tibble(
      line = lost,
      rule = as.character(str_glue("{data[lost]} não existe no repositório"))
    )
  ))
}

# Code -------------------------------------------------------------------------

# Packages named by library(), import::from() and friends, or before `::`.
list_packages <- function(pd) {
  namespaced <- pd[pd$token == "SYMBOL_PACKAGE", ]
  calls <- filter(list_calls(pd), fun %in% .load_funs)
  loaded <- map(calls$call_id, function(id) {
    kids <- children_of(pd, id)
    first <- kids[which(kids$token == "'('")[[1]] + 1, ]
    return(str_remove_all(getParseText(pd, first$id), "[\"']"))
  })
  return(tibble(
    line = c(namespaced$line1, calls$line),
    package = c(namespaced$text, as.character(unlist(loaded)))
  ))
}

check_academy_code <- function(code) {
  pd <- getParseData(parse(text = code, keep.source = TRUE))
  if (is.null(pd)) {
    return(no_findings())
  }
  blocked <- filter(list_packages(pd), package %in% names(.blocked_packages))
  advice <- unname(.blocked_packages[blocked$package])
  paths <- pd[pd$token == "STR_CONST" & str_detect(pd$text, .absolute_path), ]
  return(bind_rows(
    tibble(
      line = blocked$line,
      rule = as.character(str_glue("pacote {blocked$package}: use {advice}"))
    ),
    tibble(
      line = paths$line1,
      rule = rep("caminho absoluto: use here::here()", nrow(paths))
    )
  ))
}

# Chunks that do not parse are already reported by check_lines().
check_academy_chunks <- function(lines) {
  chunks <- list_chunks(lines)
  found <- map(seq_len(nrow(chunks)), function(i) {
    start <- chunks$start[[i]]
    if (chunks$end[[i]] == start + 1) {
      return(no_findings())
    }
    body <- lines[(start + 1):(chunks$end[[i]] - 1)]
    result <- tryCatch(check_academy_code(body), error = \(e) no_findings())
    return(mutate(result, line = line + start))
  })
  return(bind_rows(no_findings(), found))
}

# Exceptions -------------------------------------------------------------------

# A lesson that teaches an old idiom lists it in its front matter, by the text
# the rule starts with. Example: excecoes: ["group_by()"]
drop_exceptions <- function(found, exceptions) {
  exceptions <- as.character(unlist(exceptions))
  matches <- map(exceptions, \(text) str_starts(found$rule, fixed(text)))
  unused <- exceptions[!map_lgl(matches, any)]
  excused <- Reduce(`|`, matches, rep(FALSE, nrow(found)))
  return(bind_rows(
    found[!excused, ],
    tibble(
      line = rep(1L, length(unused)),
      rule = as.character(str_glue("exceção sem uso: {unused}"))
    )
  ))
}

# Entry points -----------------------------------------------------------------

check_lesson <- function(path, root = here::here()) {
  lines <- read_lines(path)
  front <- read_front_matter(lines)
  idioms <- drop_exceptions(check_lines(lines), front$excecoes)
  found <- bind_rows(
    idioms,
    check_front_matter(front, path, root),
    check_links(lines, root),
    check_academy_chunks(lines)
  )
  return(mutate(arrange(distinct(found), line), file = path, .before = 1))
}

# Files and folders that start with _ are partials or output, as in Quarto.
list_lessons <- function(folder) {
  if (!dir.exists(folder)) {
    cli::cli_abort("A pasta {.path {folder}} não existe.")
  }
  files <- list.files(folder, "\\.qmd$", recursive = TRUE)
  files <- files[!str_detect(files, "(^|/)_")]
  return(file.path(folder, files))
}
