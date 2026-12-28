test_that("status_label() covers known and unknown codes", {
  codes <- list(200L, 401L, 403L, 404L, 429L, 500L, NA)
  expect_equal(
    vapply(codes, status_label, character(1)),
    c("found", "unauthorized", "forbidden", "not_found", "quota_exceeded",
      "http_500", "connection_error")
  )
})

test_that("fetch_record() parses a valid response", {
  local_mock_api()
  rec <- fetch_record("S1053811915002700", "key")
  expect_equal(rec$scopus_id, "84881394200")
  expect_equal(rec$eid, "2-s2.0-84881394200")
  expect_equal(rec$doi, "10.1016/j.example.2015.01.001")
  expect_equal(rec$title, "Caf\u00e9, with a comma")
  expect_equal(rec$status, "found")
})

test_that("a failed connection gives an empty record", {
  local_mock_api(\(url, headers) NULL)
  rec <- fetch_record("S1053811915002700", "key")
  expect_equal(rec$status, "connection_error")
  expect_equal(rec$scopus_id, NA_character_)
})

test_that("missing fields become NA", {
  body <- list(`abstracts-retrieval-response` = list(coredata = list(eid = "e")))
  expect_equal(parse_body(body)$doi, NA_character_)
  expect_equal(parse_body(body)$scopus_id, NA_character_)
})

test_that("fetch_records() queries each PII once", {
  calls <- 0
  local_mock_api(\(url, headers) {
    calls <<- calls + 1
    mock_request(url, headers)
  })
  rec <- fetch_records(c("S1053811915002700", NA, "S1053811915002700"), "key")
  expect_equal(calls, 1)
  expect_equal(nrow(rec), 1)
})

test_that("fetch_records() stops on fatal errors and keeps earlier records", {
  local_mock_api()
  pii <- c("S1053811915002700", fake_pii(429), "S003442571730038X")
  expect_warning(rec <- fetch_records(pii, "key"), "Stopped at PII 2 of 3")
  expect_equal(rec$pii, pii)
  expect_equal(rec$status, c("found", "quota_exceeded", "not_attempted"))
})

test_that("links_to_scopus() keeps order, duplicates and unusable links", {
  local_mock_api()
  url <- c("no link", "S1053811915002700", fake_pii(404), NA,
           "S1053811915002700", fake_pii(500), fake_pii(403))
  res <- links_to_scopus(url, "key")
  expect_equal(res$url, url)
  expect_equal(
    res$status,
    c("no_pii", "found", "not_found", "no_pii", "found", "http_500", "forbidden")
  )
  expect_type(res$scopus_id, "character")
  expect_equal(is.na(res$scopus_url), res$status != "found")
  expect_named(res, c("url", "pii", "doi", "scopus_id", "eid", "title",
                      "status", "scopus_url"))
})

test_that("links_to_scopus() passes key and token to the API", {
  seen <- NULL
  local_mock_api(\(url, headers) {
    seen <<- headers
    mock_request(url, headers)
  })
  links_to_scopus("S1053811915002700", "key", insttoken = "token")
  expect_equal(seen[["X-ELS-APIKey"]], "key")
  expect_equal(seen[["X-ELS-Insttoken"]], "token")
})

test_that("links_to_scopus() accepts an empty input", {
  expect_equal(nrow(links_to_scopus(character(), "key")), 0)
})

test_that("a missing key is an error, not a connection problem", {
  withr::local_envvar(ELSEVIER_API_KEY = "")
  expect_error(links_to_scopus("S1053811915002700"), "ELSEVIER_API_KEY")
  expect_error(fetch_records("S1053811915002700"), "ELSEVIER_API_KEY")
  expect_error(fetch_record("S1053811915002700"), "ELSEVIER_API_KEY")
})
