test_that("make_scopus_url() keeps NA", {
  url <- make_scopus_url(c("2-s2.0-84881394200", NA))
  expect_match(url[1], "eid=2-s2.0-84881394200", fixed = TRUE)
  expect_equal(url[2], NA_character_)
})

test_that("write_results() round-trips Scopus IDs as text", {
  dt <- data.table::data.table(scopus_id = c("84881394200", NA), title = c("a, b", "c"))
  f <- withr::local_tempfile(fileext = ".csv")
  expect_invisible(write_results(dt, f))
  back <- data.table::fread(f, colClasses = "character", na.strings = "")
  expect_equal(back$scopus_id, dt$scopus_id)
})
