#' Read a list of links from a text file
#'
#' The file must contain one link per line. Blank lines are ignored.
#'
#' @param path Path to the text file.
#'
#' @return A character vector of links.
#' @export
#'
#' @examples
#' f <- tempfile()
#' writeLines("https://www.sciencedirect.com/science/article/pii/S0034425717302900", f)
#' read_links(f)
read_links <- function(path) {
  links <- trimws(readLines(path, warn = FALSE, encoding = "UTF-8"))
  links[nzchar(links)]
}


#' Extract the PII from ScienceDirect links
#'
#' Recognises links to articles (`/pii/S...`), book chapters (`/pii/B...`) and
#' PDFs, `linkinghub.elsevier.com` links, and bare PIIs.
#'
#' @param url Character vector of links or PIIs.
#'
#' @return A character vector as long as `url`, with `NA` where no PII is found.
#' @export
#'
#' @examples
#' extract_pii(c(
#'   "https://www.sciencedirect.com/science/article/abs/pii/S0034425717302900",
#'   "https://www.example.org"
#' ))
extract_pii <- function(url) {
  # S or B followed by 16 characters (articles, books with an ISBN-10) or by 19
  # (books with an ISBN-13); X is a valid check digit
  pattern <- "(?<![0-9A-Z])[SB](?:[0-9X]{19}|[0-9X]{16})(?![0-9A-Z])"
  position <- regexpr(pattern, url, perl = TRUE, ignore.case = TRUE)
  pii <- rep(NA_character_, length(url))
  pii[!is.na(position) & position > 0L] <- toupper(regmatches(url, position))
  pii
}
