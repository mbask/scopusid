#' Fetch the Scopus record of a single PII
#'
#' @inheritParams build_url
#' @inheritParams build_headers
#'
#' @return A one-row `data.table` with `pii`, `doi`, `scopus_id`, `eid`, `title`
#'   and `status`. The values of `status` are described in [links_to_scopus()].
#' @export
#'
#' @examplesIf nzchar(Sys.getenv("ELSEVIER_API_KEY"))
#' fetch_record("S0034425717302900")
fetch_record <- function(pii, api_key = read_credential(), insttoken = NULL) {
  resp <- request_with_retry(build_url(pii), build_headers(api_key, insttoken))
  response_to_record(pii, resp)
}


#' Fetch the Scopus records of several PIIs
#'
#' Queries the API once per distinct PII, at most 5 times per second. If the key
#' is rejected or the quota is exceeded, the function stops querying with a
#' warning, keeps the records already retrieved and marks the remaining PIIs as
#' `"not_attempted"`.
#'
#' @param pii Vector of PIIs. Duplicates and `NA` are ignored.
#' @inheritParams fetch_record
#'
#' @return A `data.table` with one row per distinct PII and the same columns as
#'   [fetch_record()].
#' @export
#'
#' @examplesIf nzchar(Sys.getenv("ELSEVIER_API_KEY"))
#' fetch_records(c("S0034425717302900", "S0034425717302900"))
fetch_records <- function(pii, api_key = read_credential(), insttoken = NULL) {
  pii <- unique(pii[!is.na(pii)])
  records <- vector("list", length(pii))
  for (i in seq_along(pii)) {
    started <- proc.time()[["elapsed"]]
    records[[i]] <- fetch_record(pii[i], api_key, insttoken)
    if (records[[i]]$status %in% c("unauthorized", "quota_exceeded")) {
      warning("Stopped at PII ", i, " of ", length(pii), ": ",
              records[[i]]$status, call. = FALSE)
      break
    }
    pace_requests(started)
  }
  # The empty record fixes the columns when no PII has been queried
  done <- rbindlist(c(list(empty_record(character(), "found")), records))
  rbind(done, empty_record(setdiff(pii, done$pii), "not_attempted"))
}


#' Look up Scopus IDs from ScienceDirect links
#'
#' Extracts the PII from each link, queries the Elsevier Abstract Retrieval API
#' and returns one row per link, in the original order. Links that point to the
#' same document are queried only once.
#'
#' The API answers only if you have a key and your institution subscribes to
#' Scopus. See `vignette("api-key", package = "scopusid")`. For a complete
#' example, see `vignette("worked-example", package = "scopusid")`.
#'
#' @param url Character vector of ScienceDirect links.
#' @param api_key Elsevier API key. By default it is read from the environment
#'   variable `ELSEVIER_API_KEY`.
#' @inheritParams fetch_record
#'
#' @return A `data.table` with columns:
#' \describe{
#'   \item{url}{input link}
#'   \item{pii}{PII extracted from the link}
#'   \item{doi}{DOI}
#'   \item{scopus_id}{Scopus ID, as character}
#'   \item{eid}{Scopus EID (`2-s2.0-...`)}
#'   \item{title}{document title}
#'   \item{status}{outcome of the lookup, see below}
#'   \item{scopus_url}{link to the Scopus page}
#' }
#'
#' @section Status values:
#' \describe{
#'   \item{found}{the record was retrieved}
#'   \item{no_pii}{the link contains no PII}
#'   \item{not_found}{the document is not in Scopus, or not yet}
#'   \item{unauthorized}{the API did not accept the key, or did not recognise your
#'     network as that of a subscribing institution; the lookup stops here}
#'   \item{forbidden}{the key is valid but has no access to this record}
#'   \item{quota_exceeded}{the key ran out of quota; the lookup stops here}
#'   \item{not_attempted}{not queried, because the lookup had stopped}
#'   \item{connection_error}{the API could not be reached}
#'   \item{http_NNN}{any other HTTP error, with its status code}
#' }
#' @export
#'
#' @examplesIf nzchar(Sys.getenv("ELSEVIER_API_KEY"))
#' links_to_scopus(c(
#'   "https://www.sciencedirect.com/science/article/pii/S0034425717302900",
#'   "https://www.example.org"
#' ))
links_to_scopus <- function(url, api_key = read_credential(), insttoken = NULL) {
  # Fail early if the key is missing, even when no link contains a PII
  force(api_key)
  links <- data.table(url = url, pii = extract_pii(url))
  records <- fetch_records(links$pii, api_key, insttoken)
  out <- records[links, on = "pii"]
  out[is.na(pii), status := "no_pii"]
  out[, scopus_url := make_scopus_url(eid)]
  setcolorder(out, "url")
  out[]
}
