# Run with: Rscript -e 'testthat::test_file("tests/test-lockfile.R")'

library(testthat)

# renv records only what it finds in the code, so a package the lessons depend on
# can be installed here and still be missing for whoever runs renv::restore().
test_that("the lockfile has the packages with a minimum version", {
  guard <- paste(readLines(here::here(".Rprofile")), collapse = " ")
  minimum <- stringr::str_match(guard, "minimum <- (c\\([^)]*\\))")[, 2]
  minimum <- eval(str2lang(minimum))
  expect_gt(length(minimum), 0)

  locked <- renv::lockfile_read(here::here("renv.lock"))$Packages
  expect_contains(names(locked), names(minimum))
  for (package in names(minimum)) {
    version <- package_version(locked[[package]]$Version)
    expect_gte(version, package_version(minimum[[package]]))
  }
})
