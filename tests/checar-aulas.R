# Check the lessons' code, front matter, links and packages. Reads chunks with
# eval: false too, which the render never runs. Exits 1 on findings.
# Rscript tests/checar-aulas.R [folder ...]

library(cli)

import::from(here, here)

source(here("tests", "aulas.R"))

# Folders with rewritten lessons. Add a collection here once it is rewritten.
.lesson_folders <- here("tutorials", c("dados", "graficos"))

folders <- commandArgs(trailingOnly = TRUE)
if (length(folders) == 0) {
  folders <- .lesson_folders[dir.exists(.lesson_folders)]
}
files <- unlist(map(folders, list_lessons))

if (length(files) == 0) {
  cli_alert_warning("Nenhuma aula encontrada.")
  quit(status = 0)
}

findings <- list_rbind(map(files, check_lesson))
if (nrow(findings) == 0) {
  cli_alert_success("Nenhum problema em {length(files)} aula{?s}.")
  quit(status = 0)
}

cli_alert_danger("{nrow(findings)} ocorrência{?s}:")
lesson_names <- basename(dirname(findings$file))
cli_li(str_glue("{lesson_names}:{findings$line} {findings$rule}"))
quit(status = 1)
