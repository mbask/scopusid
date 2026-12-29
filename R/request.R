# Base URL of the Elsevier APIs
api_base_url <- "https://api.elsevier.com"


#' Read an Elsevier credential from an environment variable
#'
#' Reads the API key or, with another value of `var`, the institutional token.
#' To request them and store them, see
#' `vignette("api-key", package = "scopusid")`.
#'
#' @param var Name of the environment variable.
#'
#' @return The credential, as a string. An error is raised if the variable is not
#'   set.
#' @export
#'
#' @examplesIf nzchar(Sys.getenv("ELSEVIER_API_KEY"))
#' key <- read_credential()
read_credential <- function(var = "ELSEVIER_API_KEY") {
  credential <- Sys.getenv(var)
  if (!nzchar(credential)) {
    stop("Environment variable ", var, " is not set.\n",
         "See vignette(\"api-key\", package = \"scopusid\")", call. = FALSE)
  }
  credential
}


#' Build the URL of an Abstract Retrieval API request
#'
#' The URL asks for the `META` view, which holds the bibliographic metadata.
#'
#' @param pii PII of the document (a single value).
#'
#' @return The URL, as a string.
#' @keywords internal
#' @importFrom curl curl_escape
build_url <- function(pii) {
  paste0(api_base_url, "/content/abstract/pii/", curl_escape(pii), "?view=META")
}


#' Build the headers of an API request
#'
#' @param api_key Elsevier API key. By default it is read from the environment
#'   variable `ELSEVIER_API_KEY`.
#' @param insttoken Optional institutional token, for use outside the
#'   institution's network. `NULL` if not available.
#'
#' @return A named list of headers.
#' @keywords internal
build_headers <- function(api_key, insttoken = NULL) {
  headers <- list(Accept = "application/json", `X-ELS-APIKey` = api_key)
  if (!is.null(insttoken)) headers[["X-ELS-Insttoken"]] <- insttoken
  headers
}


#' Perform a GET request without stopping on errors
#'
#' HTTP errors are returned like any other response. The request is abandoned
#' after 60 seconds.
#'
#' @param url URL to request.
#' @param headers Named list of headers.
#'
#' @return A list with, among others, `status_code` and the raw vector
#'   `content`, or `NULL` (with a warning) if the connection fails.
#' @keywords internal
#' @importFrom curl new_handle handle_setheaders curl_fetch_memory
perform_request <- function(url, headers) {
  # Errors made while building the request must not be taken for network errors
  force(url)
  handle <- handle_setheaders(new_handle(timeout = 60), .list = headers)
  tryCatch(curl_fetch_memory(url, handle), error = \(e) {
    warning("Connection failed: ", conditionMessage(e), call. = FALSE)
    NULL
  })
}


#' Is a response a transient error?
#'
#' @param resp A response returned by [perform_request()], or `NULL`.
#'
#' @return `TRUE` for HTTP status 429 (too many requests) and 503 (service
#'   unavailable), `FALSE` otherwise.
#' @keywords internal
is_transient <- function(resp) {
  !is.null(resp) && resp$status_code %in% c(429L, 503L)
}


#' Seconds to wait before the next try
#'
#' @param tries Number of tries already made.
#'
#' @return 1, 2, 4, ... seconds.
#' @keywords internal
retry_delay <- function(tries) {
  2^(tries - 1)
}


#' Perform a request, trying again on transient errors
#'
#' @inheritParams perform_request
#' @param max_tries Maximum number of tries.
#'
#' @return The last response, as in [perform_request()].
#' @keywords internal
request_with_retry <- function(url, headers, max_tries = 3) {
  resp <- perform_request(url, headers)
  tries <- 1
  while (is_transient(resp) && tries < max_tries) {
    Sys.sleep(retry_delay(tries))
    resp <- perform_request(url, headers)
    tries <- tries + 1
  }
  resp
}


#' Keep a minimum interval between requests
#'
#' @param started Elapsed time, from [proc.time()], when the last request began.
#' @param interval Minimum number of seconds between the start of two requests.
#'   The default allows 5 requests per second.
#'
#' @return `NULL`, invisibly.
#' @keywords internal
pace_requests <- function(started, interval = 0.2) {
  elapsed <- proc.time()[["elapsed"]] - started
  Sys.sleep(max(0, interval - elapsed))
}
