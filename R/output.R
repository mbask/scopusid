#' Build links to Scopus document pages
#'
#' @param eid Character vector of Scopus EIDs (`2-s2.0-...`).
#'
#' @return A character vector of links, `NA` where the EID is missing.
#' @export
#'
#' @examples
#' make_scopus_url("2-s2.0-84881394200")
make_scopus_url <- function(eid) {
  fifelse(
    is.na(eid), NA_character_,
    paste0("https://www.scopus.com/record/display.uri?eid=", eid, "&origin=inward")
  )
}


#' Write the results to a CSV file
#'
#' Read the file back with `fread(path, colClasses = "character")`, otherwise
#' Scopus IDs are converted to numbers.
#'
#' @param dt A `data.table` returned by [links_to_scopus()].
#' @param path Path to the CSV file.
#'
#' @return `dt`, invisibly.
#' @export
#'
#' @examples
#' dt <- data.table::data.table(scopus_id = "84881394200", status = "found")
#' write_results(dt, tempfile(fileext = ".csv"))
write_results <- function(dt, path) {
  fwrite(dt, path)
  invisible(dt)
}
