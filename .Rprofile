source("renv/activate.R")
# Nothing here may change what a chart or a table looks like: the reader copies
# the code from the lesson and must get the same result.

# Outside UTF-8, a render writes broken text into the charts and _freeze/ silently.
if (!isTRUE(l10n_info()[["UTF-8"]])) {
  stop(
    "Este site exige um locale UTF-8. Rode: export LC_ALL=en_US.UTF-8",
    call. = FALSE
  )
}
# Minimum versions: theme_sub_*() in ggplot2, recode_values(), replace_values()
# and filter_out() in dplyr.
local({
  minimum <- c(ggplot2 = "4.0.1", dplyr = "1.2.0", tidyr = "1.3.0")
  for (package in names(minimum)) {
    installed <- requireNamespace(package, quietly = TRUE)
    if (
      installed && utils::packageVersion(package) < minimum[[package]]
    ) {
      stop(
        sprintf("Este site exige %s >= %s.", package, minimum[[package]]),
        call. = FALSE
      )
    }
  }
})
# The render fails on any deprecated call.
options(lifecycle_verbosity = "error")
