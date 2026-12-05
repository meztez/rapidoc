## R CMD check results

Local check (`devtools::check(remote = TRUE, manual = TRUE)` on R 4.6.2, Fedora Linux 45):

0 errors ✔ | 0 warnings ✔ | 0 notes ✔

## Downstream dependencies

We checked all 4 CRAN reverse dependencies (`plumber` 1.3.3, `plumber2` 0.2.0,
`routr` 2.0.0, and `vetiver` 0.2.8), comparing `R CMD check` results between
CRAN `rapidoc` 9.3.4 and dev `rapidoc` 15.0.0:

* 0 new problems (0 new errors, 0 new warnings, 0 new notes; all 2,608
  reverse-dependency testthat assertions pass identically).
* Live headless Chromium verification confirmed zero console/HTTP errors and
  intact rendering across `plumber`, `plumber2`/`routr`, and `vetiver`.

## Notes

* This is an update release bundling RapiDoc 15.0.0 with backward-compatibility
  mappings for legacy RapiDoc v9/v10 styling attributes.
