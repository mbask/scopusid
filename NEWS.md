# scopusid 0.3.0

* `get_api_key()` is now called `read_credential()`, because `rscopus` has a
  function with the old name. It also reads the institutional token.
* The vignette `worked-example` holds stored output, so building the package no
  longer replaces any of its functions.
* `DESCRIPTION` follows the CRAN conventions and links to the repository.

# scopusid 0.2.1

* New vignette, `vignette("worked-example")`, with two real articles and an
  explanation of all the results that `links_to_scopus()` can return.
* The examples use an article verified to be in Scopus.
* The test suite uses tinytest in place of testthat.

# scopusid 0.2.0

* New vignette, `vignette("api-key")`, on how to get and install an Elsevier API
  key and on the need for an institutional Scopus subscription.
* `curl` and `jsonlite` replace `httr2`: the package now installs 3 packages
  from CRAN instead of 15.
* `fetch_record()`, `fetch_records()` and `links_to_scopus()` have an explicit
  `insttoken` argument in place of `...`. The API address can no longer be
  changed.

# scopusid 0.1.0

* First version.
