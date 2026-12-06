# source("scripts/download_rapidoc_ui.R")
# Set RAPIDOC_FORCE=1 to run non-interactively; set RAPIDOC_VERSION to pin a specific version.

local({
  inst <- "./inst/dist"
  preserve_files <- c("plumber.svg", "index.html")
  target_tag <- Sys.getenv("RAPIDOC_VERSION", unset = "latest")
  if (!nzchar(target_tag)) {
    target_tag <- "latest"
  }

  # Read version metadata from npm/unpkg package.json (robust across banner changes)
  pkg_json_url <- sprintf("https://unpkg.com/rapidoc@%s/package.json", target_tag)
  pkg_json_lines <- readLines(pkg_json_url, warn = FALSE)
  if (requireNamespace("jsonlite", quietly = TRUE)) {
    pkg_meta <- jsonlite::fromJSON(paste(pkg_json_lines, collapse = "\n"))
    latest_version <- pkg_meta$version
  } else {
    pkg_text <- paste(pkg_json_lines, collapse = "\n")
    m <- regexec('"version"\\s*:\\s*"([^"]+)"', pkg_text)
    matched <- regmatches(pkg_text, m)[[1]]
    if (length(matched) < 2L) {
      stop("Could not parse RapiDoc version from ", pkg_json_url)
    }
    latest_version <- matched[2L]
  }

  desc <- read.dcf("DESCRIPTION")
  desc_version <- unname(desc[1, "Version"])
  r_version <- gsub("[a-zA-Z-]", "", latest_version)

  if (r_version == desc_version) {
    message("RapiDoc versions match (", desc_version, ")")
    return()
  }

  if (!interactive() && !nzchar(Sys.getenv("RAPIDOC_FORCE"))) {
    stop(
      "Different RapiDoc version found. Current: '", desc_version,
      "'. New: '", r_version, "'. JS: '", latest_version, "'"
    )
  }

  # Remove previously vendored upstream assets while preserving package-owned files
  flist <- dir(inst, full.names = TRUE)
  flist <- flist[!basename(flist) %in% preserve_files]
  unlink(flist, recursive = TRUE)

  # Download pinned version artifacts from unpkg
  base_url <- sprintf("https://unpkg.com/rapidoc@%s/dist", latest_version)
  required_files <- c("rapidoc-min.js")
  optional_files <- c("rapidoc-min.js.LICENSE.txt", "oauth-receiver.html")

  for (fname in required_files) {
    utils::download.file(
      sprintf("%s/%s", base_url, fname),
      file.path(inst, fname),
      quiet = TRUE,
      mode = "wb"
    )
  }
  for (fname in optional_files) {
    dest <- file.path(inst, fname)
    ok <- tryCatch({
      utils::download.file(
        sprintf("%s/%s", base_url, fname),
        dest,
        quiet = TRUE,
        mode = "wb"
      )
      TRUE
    }, error = function(e) {
      if (file.exists(dest)) unlink(dest)
      FALSE
    })
    if (!ok) {
      message("Optional upstream file not available: ", fname)
    }
  }

  # Localize any remote Google Fonts URLs if a future upstream release introduces them
  js_path <- file.path(inst, "rapidoc-min.js")
  js_lines <- readLines(js_path, warn = FALSE)
  font_matches <- regmatches(js_lines, gregexpr("url\\(https://fonts\\.gstatic\\.com/[^\\)]+\\)", js_lines))
  font_urls <- unique(gsub("^url\\(\\s*|\\s*\\)$", "", unlist(font_matches)))
  if (length(font_urls) > 0L) {
    for (ft in font_urls) {
      subpath <- sub("^https://fonts\\.gstatic\\.com/", "", ft)
      ftpath <- file.path(inst, subpath)
      if (!dir.exists(dirname(ftpath))) {
        dir.create(dirname(ftpath), recursive = TRUE)
      }
      utils::download.file(ft, ftpath, quiet = TRUE, mode = "wb")
    }
    js_lines <- gsub("https://fonts\\.gstatic\\.com/([^\\)]+)", "'./\\1'", js_lines)
    writeLines(js_lines, js_path)
    message("Localized ", length(font_urls), " remote font file(s)")
  }

  message("Updated ./inst/dist to version: ", latest_version)

  # Save version to DESCRIPTION
  desc_lines <- readLines("DESCRIPTION")
  desc_lines[grepl("^Version: ", desc_lines)] <- paste0("Version: ", r_version)
  writeLines(desc_lines, "DESCRIPTION")
  message("Updated ./DESCRIPTION to version: ", r_version)

  # Prepend NEWS.md entry if not already present
  news_lines <- readLines("NEWS.md")
  news_header <- paste0("# rapidoc ", r_version)
  if (!any(news_lines == news_header)) {
    news_txt <- paste0(
      news_header, "\n",
      "\n",
      "- Adds support for RapiDoc ", latest_version, "\n",
      "\n",
      paste0(news_lines, collapse = "\n")
    )
    writeLines(news_txt, "NEWS.md")
    message("Updated ./NEWS.md")
  }
})
