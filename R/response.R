#' Convert an HTTP status code to an outcome label
#'
#' @param code HTTP status code (a single value), `NA` if the connection failed.
#'
#' @return One of `"found"`, `"unauthorized"`, `"forbidden"`, `"not_found"`,
#'   `"quota_exceeded"`, `"connection_error"` or `"http_<code>"`.
#' @keywords internal
status_label <- function(code) {
  if (is.na(code)) return("connection_error")
  switch(as.character(code),
    "200" = "found",
    "401" = "unauthorized",
    "403" = "forbidden",
    "404" = "not_found",
    "429" = "quota_exceeded",
    paste0("http_", code)
  )
}


#' Remove the `SCOPUS_ID:` prefix from an identifier
#'
#' @param x Character vector, for example `"SCOPUS_ID:84881394200"`.
#'
#' @return A character vector with the number only.
#' @keywords internal
strip_scopus_prefix <- function(x) {
  sub("^SCOPUS_ID:", "", x)
}


#' Get a field from a list, or `NA` if it is missing
#'
#' @param x A named list.
#' @param name Name of the field.
#'
#' @return The value as character, or `NA`.
#' @keywords internal
get_field <- function(x, name) {
  value <- x[[name]]
  if (is.null(value)) NA_character_ else as.character(value)
}


#' Decode a JSON response body
#'
#' @param content Raw vector with UTF-8 encoded JSON.
#'
#' @return A list.
#' @keywords internal
#' @importFrom jsonlite parse_json
decode_json <- function(content) {
  text <- rawToChar(content)
  Encoding(text) <- "UTF-8"
  parse_json(text)
}


#' Extract bibliographic metadata from a response body
#'
#' @param body List parsed from the JSON returned by the Abstract Retrieval API.
#'
#' @return A one-row `data.table` with `doi`, `scopus_id`, `eid` and `title`.
#' @keywords internal
parse_body <- function(body) {
  core <- body[["abstracts-retrieval-response"]][["coredata"]]
  data.table(
    doi       = get_field(core, "prism:doi"),
    scopus_id = strip_scopus_prefix(get_field(core, "dc:identifier")),
    eid       = get_field(core, "eid"),
    title     = get_field(core, "dc:title")
  )
}


#' Create records that carry an outcome but no metadata
#'
#' @param pii Vector of PIIs, possibly empty.
#' @param status Outcome label, the same for all PIIs.
#'
#' @return A `data.table` with one row per PII and metadata set to `NA`.
#' @keywords internal
empty_record <- function(pii, status) {
  blank <- rep(NA_character_, length(pii))
  data.table(
    pii = pii, doi = blank, scopus_id = blank,
    eid = blank, title = blank, status = rep_len(status, length(pii))
  )
}


#' Convert an API response to a record
#'
#' @param pii The requested PII.
#' @param resp A response returned by [perform_request()], or `NULL`.
#'
#' @return A one-row `data.table` with `pii`, `doi`, `scopus_id`, `eid`, `title`
#'   and `status`.
#' @keywords internal
response_to_record <- function(pii, resp) {
  status <- status_label(if (is.null(resp)) NA else resp$status_code)
  if (status != "found") return(empty_record(pii, status))
  data.table(pii = pii, parse_body(decode_json(resp$content)), status = status)
}
