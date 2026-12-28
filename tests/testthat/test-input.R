test_that("read_links() trims lines and drops blank ones", {
  f <- withr::local_tempfile(lines = c("  a ", "", "b"))
  expect_equal(read_links(f), c("a", "b"))
})

test_that("extract_pii() handles the common link formats", {
  base <- "https://www.sciencedirect.com/science/"
  pii <- "S1053811915002700"
  expect_equal(extract_pii(paste0(base, "article/pii/", pii)), pii)
  expect_equal(extract_pii(paste0(base, "article/abs/pii/", pii, "?via%3Dihub")), pii)
  expect_equal(extract_pii(paste0("https://linkinghub.elsevier.com/retrieve/pii/", pii)), pii)
  expect_equal(extract_pii(tolower(pii)), pii)
})

test_that("extract_pii() handles check digit X, PDFs and book chapters", {
  pdf <- paste0(
    "https://www.sciencedirect.com/science/article/pii/S003442571730038X/pdfft",
    "?md5=b0123456789012345678901234567890&pid=1-s2.0-S003442571730038X-main.pdf"
  )
  book <- "https://www.sciencedirect.com/science/chapter/abs/pii/B9780123749277500059"
  expect_equal(extract_pii(pdf), "S003442571730038X")
  expect_equal(extract_pii(book), "B9780123749277500059")
})

test_that("extract_pii() returns NA when there is no PII", {
  url <- c("https://doi.org/10.1016/j.rse.2017.01.001", NA, "")
  expect_equal(extract_pii(url), rep(NA_character_, 3))
  expect_equal(extract_pii(character()), character())
})
