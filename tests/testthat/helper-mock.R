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

# Replace the network and the waiting times until the calling test ends
local_mock_api <- function(request = mock_request, env = parent.frame()) {
  testthat::local_mocked_bindings(
    perform_request = request,
    pace_requests = \(...) NULL,
    retry_delay = \(...) 0,
    .package = "scopusid",
    .env = env
  )
}

# Build a fake PII that ends with the given three digits
fake_pii <- function(ending) sprintf("S0000000000000%03d", ending)
