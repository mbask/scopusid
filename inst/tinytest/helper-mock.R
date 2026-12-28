# Mocking helpers for the test suite. tinytest does not source helper files
# automatically, so the test files that need them source this file:
#   source("helper-mock.R", local = TRUE)

# Build a simulated response, in the format returned by perform_request()
mock_response <- function(code, body = list()) {
  json <- jsonlite::toJSON(body, auto_unbox = TRUE)
  list(status_code = code, content = charToRaw(enc2utf8(json)))
}

# Simulated Abstract Retrieval API: the last three characters of the PII choose
# the HTTP status, anything else returns a valid record
mock_request <- function(url, headers) {
  pii <- sub("\\?.*$", "", basename(url))
  code <- suppressWarnings(as.integer(substring(pii, nchar(pii) - 2L)))
  if (code %in% c(401L, 403L, 404L, 429L, 500L, 503L)) {
    return(mock_response(code))
  }
  core <- list(
    `dc:identifier` = "SCOPUS_ID:84881394200",
    eid = "2-s2.0-84881394200",
    `prism:doi` = "10.1016/j.example.2015.01.001",
    `dc:title` = "Caf\u00e9, with a comma"
  )
  mock_response(200L, list(`abstracts-retrieval-response` = list(coredata = core)))
}

# Build a fake PII that ends with the given three digits
fake_pii <- function(ending) sprintf("S0000000000000%03d", ending)

# Run code with the network and the waiting times simulated: perform_request()
# is replaced by request (by default mock_request()), while pace_requests() and
# retry_delay() do nothing. The original bindings are restored when code ends,
# also if it raises an error.
with_mock_api <- function(code, request = mock_request) {
  ns <- asNamespace("scopusid")
  mocks <- list(
    perform_request = request,
    pace_requests = \(...) NULL,
    retry_delay = \(...) 0
  )
  was_locked <- vapply(names(mocks), bindingIsLocked, logical(1), env = ns)
  old <- mget(names(mocks), envir = ns)
  for (i in seq_along(mocks)) {
    if (was_locked[i]) unlockBinding(names(mocks)[i], ns)
    assign(names(mocks)[i], mocks[[i]], envir = ns)
  }
  on.exit({
    for (i in seq_along(mocks)) {
      nm <- names(mocks)[i]
      if (was_locked[i]) unlockBinding(nm, ns)
      assign(nm, old[[i]], envir = ns)
      if (was_locked[i]) lockBinding(nm, ns)
    }
  })
  force(code)
}