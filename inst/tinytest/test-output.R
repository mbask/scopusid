# make_scopus_url() keeps NA
url <- make_scopus_url(c("2-s2.0-84881394200", NA))
expect_true(grepl("eid=2-s2.0-84881394200", url[1], fixed = TRUE))
expect_equal(url[2], NA_character_)

# write_results() round-trips Scopus IDs as text
dt <- data.table::data.table(scopus_id = c("84881394200", NA), title = c("a, b", "c"))
f <- tempfile(fileext = ".csv")
out <- withVisible(write_results(dt, f))
expect_false(out$visible)
back <- data.table::fread(f, colClasses = "character", na.strings = "")
expect_equal(back$scopus_id, dt$scopus_id)
unlink(f)