# scopusid

Look up Scopus IDs from ScienceDirect links.

A ScienceDirect URL contains the PII of a document, not its Scopus ID, and the
two are unrelated. `scopusid` extracts the PII from each link and asks the
Elsevier Abstract Retrieval API for the matching Scopus record.

## Requirements

- R 4.1 or later.
- **Affiliation with an institution that subscribes to Scopus.** Without it, the
  API does not return any data.
- A free Elsevier API key.

The vignette explains how to check the subscription and how to get and install
the key: `vignette("api-key", package = "scopusid")`.

## Installation

```r
install.packages(c("remotes", "knitr", "rmarkdown"))
remotes::install_github("mbask/scopusid", build_vignettes = TRUE)
```

`knitr` and `rmarkdown` are needed only to build the vignettes. The package itself
uses `curl`, `data.table` and `jsonlite`, which have no further dependencies.

## Usage

```r
library(scopusid)

links <- read_links("links.txt")   # one link per line
res <- links_to_scopus(links)

res[status != "found"]             # what is missing, and why
write_results(res, "scopus_ids.csv")
```

Read the CSV back with all columns as text, otherwise Scopus IDs become numbers:

```r
data.table::fread("scopus_ids.csv", colClasses = "character")
```

## Output

One row per link, in the original order. For a worked example and the meaning of
every result, see `vignette("worked-example", package = "scopusid")`.

| Column | Content |
|---|---|
| `url` | input link |
| `pii` | PII extracted from the link |
| `doi` | DOI |
| `scopus_id` | Scopus ID, as text |
| `eid` | Scopus EID (`2-s2.0-...`) |
| `title` | document title |
| `status` | outcome of the lookup, see `?links_to_scopus` |
| `scopus_url` | link to the Scopus page |

## Development

```r
devtools::document()
devtools::check()
```

To run the tests alone, with the package loaded:

```r
pkgload::load_all()
tinytest::run_test_dir()
```

The tests use tinytest and simulated responses: they need neither a key nor a
connection.

The vignette `worked-example.Rmd` holds stored output and is generated from
`worked-example.Rmd.orig`. Edit the latter, install the package, and run this in a
terminal, from the package folder:

```
Rscript -e 'knitr::knit("vignettes/worked-example.Rmd.orig", "vignettes/worked-example.Rmd")'
```

This package is not affiliated with or endorsed by Elsevier.
