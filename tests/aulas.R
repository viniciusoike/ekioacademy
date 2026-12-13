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
.home_path <- "^[\"'](/Users/|/home/|~/|[A-Za-z]:[/\\\\])"
.unix_path <- "^[\"']/[A-Za-z]"
.file_funs <- paste0(
  "^(read|write|save|load|source|file|unzip|untar|scan|fread|fwrite|",
  "list\\.files|dir\\.|dir_|excel_|ggsave|setwd)"
)
.data_url <- "https://academy\\.ekio\\.io/(dados/[^\\s\"'`<>()\\[\\]?#]+)"

# Page -------------------------------------------------------------------------

# The front matter as a list, or NULL when the YAML is missing or invalid.
read_front_matter <- function(lines) {
  fences <- which(str_detect(lines, "^---\\s*$"))
  if (length(fences) < 2 || fences[[1]] != 1) {
    return(NULL)
  }
  yaml <- str_flatten(lines[seq(2, fences[[2]] - 1)], "\n")
  front <- tryCatch(yaml.load(yaml), error = \(e) NULL)
  return(if (is.list(front)) front else NULL)
}

is_blank <- function(value) {
  return(length(value) == 0 || all(is.na(value) | value == ""))
}

check_front_matter <- function(front, path, root) {
  if (is.null(front)) {
    fields <- str_flatten_comma(.required_fields)
    rule <- str_glue("sem front matter ou com YAML inválido: {fields}")
    return(tibble(line = 1L, rule = as.character(rule)))
  }
  values <- map(.required_fields, \(field) front[[field]])
  blank <- map_lgl(values, is_blank)
  several <- lengths(values) > 1
  rules <- c(
    str_glue("front matter sem {.required_fields[blank]}:"),
    str_glue("{.required_fields[several]}: aceita um valor só")
  )
  if (!is_blank(front$image) && length(front$image) == 1) {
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
  # A sentence may end right after the address.
  data <- map(str_match_all(lines, .data_url), \(found) {
    return(URLdecode(str_remove(found[, 2], "[.,;:!*_]+$")))
  })
  links <- tibble(
    line = rep(seq_along(lines), lengths(data)),
    file = as.character(unlist(data))
  )
  lost <- filter_out(links, file.exists(file.path(root, file)))
  return(bind_rows(
    tibble(line = old, rule = rep("link para o restateinsight", length(old))),
    tibble(
      line = lost$line,
      rule = as.character(str_glue("{lost$file} não existe no repositório"))
    )
  ))
}

# Code -------------------------------------------------------------------------

# The package a loading call names, or NA when it names none or uses a variable.
loaded_package <- function(call) {
  args <- as.list(call)[-1]
  labels <- names(args) %||% rep("", length(args))
  if (isTRUE(args$character.only)) {
    return(NA_character_)
  }
  chosen <- which(labels %in% c("package", ".from"))
  if (length(chosen) == 0) {
    chosen <- which(labels == "")
  }
  if (length(chosen) == 0) {
    return(NA_character_)
  }
  package <- args[[chosen[[1]]]]
  named <- is.character(package) || is.symbol(package)
  return(if (named) as.character(package) else NA_character_)
}

# Packages named by library(), import::from() and friends, or before `::`.
list_packages <- function(pd, calls) {
  namespaced <- pd[pd$token == "SYMBOL_PACKAGE", ]
  loading <- filter(calls, fun %in% .load_funs)
  loaded <- map(loading$call_id, function(id) {
    return(loaded_package(str2lang(getParseText(pd, id))))
  })
  return(tibble(
    line = c(namespaced$line1, loading$line),
    package = c(namespaced$text, as.character(unlist(loaded)))
  ))
}

# A home folder is wrong anywhere. Other strings that start with a slash are
# paths only inside a call that reads or writes files.
check_paths <- function(pd, calls) {
  strings <- pd[pd$token == "STR_CONST", ]
  in_file_call <- map_lgl(strings$id, function(id) {
    return(any(str_detect(enclosing_funs(pd, calls, id), .file_funs)))
  })
  local <- str_detect(strings$text, .home_path) |
    (str_detect(strings$text, .unix_path) & in_file_call)
  lines <- strings$line1[local]
  rule <- "caminho absoluto: use here::here()"
  return(tibble(line = lines, rule = rep(rule, length(lines))))
}

check_academy_code <- function(code) {
  pd <- getParseData(parse(text = code, keep.source = TRUE))
  if (is.null(pd)) {
    return(no_findings())
  }
  # A top-level comment has a negative parent, which is not a node.
  pd <- pd[pd$parent >= 0, ]
  calls <- list_calls(pd)
  blocked <- filter(
    list_packages(pd, calls),
    package %in% names(.blocked_packages)
  )
  advice <- unname(.blocked_packages[blocked$package])
  return(bind_rows(
    tibble(
      line = blocked$line,
      rule = as.character(str_glue("pacote {blocked$package}: use {advice}"))
    ),
    check_paths(pd, calls)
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
