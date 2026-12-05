#' Path to RapiDoc Resources
#'
#' Retrieves the path to rapidoc resources.
#'
#' @examples
#' \dontrun{
#' if (interactive() && requireNamespace("httpuv", quietly = TRUE)) {
#'   srv <- httpuv::startServer(
#'     "127.0.0.1", 8080,
#'     list(staticPaths = list("/" = rapidoc_path()))
#'   )
#'   browseURL("http://127.0.0.1:8080/")
#'   # When done: httpuv::stopServer(srv)
#' } else {
#'   print(paste("You can explore rapidoc resources under: ", rapidoc_path()))
#' }
#' }
#' @export
#' @rdname rapidoc_path
rapidoc_path <- function() {
  system.file(
    "dist",
    package = "rapidoc"
  )
}

#' Path to Rapidoc Index
#'
#' Retrieves the path to the rapidoc index file. Note that RapiDoc v15 loads
#' \code{rapidoc-min.js} as an ES module, so \code{index.html} should be served
#' over HTTP (e.g. via \code{httpuv}, \code{plumber}, or \code{fiery}) rather
#' than opened directly via \code{file://}.
#'
#' @examples
#' \dontrun{
#' if (interactive() && requireNamespace("httpuv", quietly = TRUE)) {
#'   srv <- httpuv::startServer(
#'     "127.0.0.1", 8080,
#'     list(staticPaths = list("/" = rapidoc_path()))
#'   )
#'   browseURL("http://127.0.0.1:8080/index.html")
#'   # When done: httpuv::stopServer(srv)
#' } else {
#'   print(paste("You can use rapidoc under: ", rapidoc_index()))
#' }
#' }
#' @export
#' @rdname rapidoc_index
rapidoc_index <- function() {
  file.path(rapidoc_path(), "index.html")
}

is_light_hex_color <- function(color) {
  if (!is.character(color) || length(color) != 1L || is.na(color)) {
    return(NA)
  }
  hex <- trimws(color)
  if (!grepl("^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$", hex)) {
    return(NA)
  }
  hex <- sub("^#", "", hex)
  if (nchar(hex) == 3L) {
    chars <- strsplit(hex, "", fixed = TRUE)[[1L]]
    hex <- paste0(rep(chars, each = 2L), collapse = "")
  }
  r <- strtoi(substr(hex, 1L, 2L), base = 16L)
  g <- strtoi(substr(hex, 3L, 4L), base = 16L)
  b <- strtoi(substr(hex, 5L, 6L), base = 16L)
  (r * 299 + g * 587 + b * 114) / 1000 >= 128
}

sanitize_css_value <- function(val) {
  gsub("[;{}<>]", "", trimws(as.character(val)[1L]))
}

escape_html_attr <- function(val) {
  val <- gsub("&", "&amp;", as.character(val)[1L], fixed = TRUE)
  val <- gsub("\"", "&quot;", val, fixed = TRUE)
  val <- gsub("<", "&lt;", val, fixed = TRUE)
  val <- gsub(">", "&gt;", val, fixed = TRUE)
  val
}

is_unset_or_system_scheme <- function(val) {
  is.null(val) || identical(tolower(trimws(as.character(val)[1L])), "system")
}

translate_legacy_options <- function(rapidoc_options) {
  host_vars <- character()
  css_rules <- character()

  # Legacy theme="light" / "dark" (removed in RapiDoc v15) -> color-scheme
  theme_val <- rapidoc_options[["theme"]]
  if (!is.null(theme_val)) {
    theme_lower <- tolower(trimws(as.character(theme_val)[1L]))
    if (theme_lower %in% c("light", "dark")) {
      if (is_unset_or_system_scheme(rapidoc_options[["color-scheme"]])) {
        rapidoc_options[["color-scheme"]] <- theme_lower
      }
      rapidoc_options[["theme"]] <- NULL
    }
  }

  # Legacy font-size (removed in RapiDoc v11) -> scale
  font_size_val <- rapidoc_options[["font-size"]]
  if (!is.null(font_size_val)) {
    if (is.null(rapidoc_options[["scale"]])) {
      fs <- tolower(trimws(as.character(font_size_val)[1L]))
      if (fs == "default") {
        rapidoc_options[["scale"]] <- "default"
      } else if (fs %in% c("large", "largest")) {
        rapidoc_options[["scale"]] <- "lg"
      }
    }
    rapidoc_options[["font-size"]] <- NULL
  }

  # Legacy default-schema-tab="model" (removed in RapiDoc v15) -> "schema"
  dst_val <- rapidoc_options[["default-schema-tab"]]
  if (!is.null(dst_val) && identical(tolower(trimws(as.character(dst_val)[1L])), "model")) {
    rapidoc_options[["default-schema-tab"]] <- "schema"
  }

  # Legacy mcp="none" (removed in RapiDoc v15) -> "false"
  mcp_val <- rapidoc_options[["mcp"]]
  if (!is.null(mcp_val) && identical(tolower(trimws(as.character(mcp_val)[1L])), "none")) {
    rapidoc_options[["mcp"]] <- "false"
  }

  # Legacy bg-color -> CSS custom properties (--background, --card, --border, --sidebar)
  bg_val <- rapidoc_options[["bg-color"]]
  if (!is.null(bg_val)) {
    css_val <- sanitize_css_value(bg_val)
    if (nzchar(css_val)) {
      host_vars <- c(
        host_vars,
        paste0("--background: ", css_val, ";"),
        "--card: color-mix(in srgb, var(--background) 92%, var(--foreground));",
        "--border: color-mix(in srgb, var(--background) 85%, var(--foreground));"
      )
      if (is.null(rapidoc_options[["nav-bg-color"]])) {
        host_vars <- c(host_vars, paste0("--sidebar: ", css_val, ";"))
      }
      if (is_unset_or_system_scheme(rapidoc_options[["color-scheme"]])) {
        bg_is_light <- is_light_hex_color(css_val)
        if (isTRUE(bg_is_light)) {
          rapidoc_options[["color-scheme"]] <- "light"
        } else if (identical(bg_is_light, FALSE)) {
          rapidoc_options[["color-scheme"]] <- "dark"
        }
      }
    }
    rapidoc_options[["bg-color"]] <- NULL
  }

  # Legacy text-color -> CSS custom properties (--foreground, --heading-color, --sidebar-foreground)
  text_val <- rapidoc_options[["text-color"]]
  if (!is.null(text_val)) {
    css_val <- sanitize_css_value(text_val)
    if (nzchar(css_val)) {
      host_vars <- c(
        host_vars,
        paste0("--foreground: ", css_val, ";"),
        paste0("--heading-color: ", css_val, ";")
      )
      if (is.null(rapidoc_options[["nav-text-color"]])) {
        host_vars <- c(host_vars, paste0("--sidebar-foreground: ", css_val, ";"))
      }
    }
    rapidoc_options[["text-color"]] <- NULL
  }

  # Legacy header-color -> ::part(section-header) with contrast-aware foreground and input box
  header_val <- rapidoc_options[["header-color"]]
  if (!is.null(header_val)) {
    css_val <- sanitize_css_value(header_val)
    if (nzchar(css_val)) {
      is_light <- is_light_hex_color(css_val)
      if (isTRUE(is_light)) {
        css_rules <- c(
          css_rules,
          paste0(
            "rapi-doc#thedoc::part(section-header) { background: ",
            css_val, "; color: #111111; }"
          ),
          paste0(
            "rapi-doc#thedoc::part(textbox-spec-url) { ",
            "background: rgba(255, 255, 255, 0.75); color: #111111; ",
            "border-color: rgba(0, 0, 0, 0.2); }"
          )
        )
      } else if (identical(is_light, FALSE)) {
        css_rules <- c(
          css_rules,
          paste0(
            "rapi-doc#thedoc::part(section-header) { background: ",
            css_val, "; color: #ffffff; }"
          ),
          paste0(
            "rapi-doc#thedoc::part(textbox-spec-url) { ",
            "background: rgba(0, 0, 0, 0.25); color: #ffffff; ",
            "border-color: rgba(255, 255, 255, 0.2); }"
          )
        )
      } else {
        css_rules <- c(
          css_rules,
          paste0("rapi-doc#thedoc::part(section-header) { background: ", css_val, "; }")
        )
      }
    }
    rapidoc_options[["header-color"]] <- NULL
  }

  # Legacy navigation and font CSS variable mappings
  var_map <- c(
    "nav-bg-color" = "--sidebar",
    "nav-text-color" = "--sidebar-foreground",
    "nav-hover-bg-color" = "--sidebar-accent",
    "nav-hover-text-color" = "--sidebar-accent-foreground",
    "nav-accent-color" = "--sidebar-primary",
    "nav-accent-text-color" = "--sidebar-primary",
    "regular-font" = "--font-sans",
    "mono-font" = "--font-mono"
  )
  for (attr_name in names(var_map)) {
    val <- rapidoc_options[[attr_name]]
    if (!is.null(val)) {
      css_val <- sanitize_css_value(val)
      if (nzchar(css_val)) {
        host_vars <- c(host_vars, paste0(var_map[[attr_name]], ": ", css_val, ";"))
      }
      rapidoc_options[[attr_name]] <- NULL
    }
  }

  # Legacy nav-item-spacing (removed in RapiDoc v15) -> --sidebar-item-padding
  spacing_val <- rapidoc_options[["nav-item-spacing"]]
  if (!is.null(spacing_val)) {
    sp <- tolower(trimws(as.character(spacing_val)[1L]))
    padding <- switch(
      sp,
      compact = "0.1875rem 0.625rem",
      default = "0.3125rem 0.625rem",
      relaxed = "0.5rem 0.625rem",
      NULL
    )
    if (!is.null(padding)) {
      host_vars <- c(host_vars, paste0("--sidebar-item-padding: ", padding, ";"))
    }
    rapidoc_options[["nav-item-spacing"]] <- NULL
  }

  if (length(host_vars) > 0L) {
    css_rules <- c(
      paste0("rapi-doc#thedoc { ", paste(host_vars, collapse = " "), " }"),
      css_rules
    )
  }

  list(
    options = rapidoc_options,
    css = paste(css_rules, collapse = "\n")
  )
}

#' RapiDoc Index File with OpenAPI Path
#'
#' Produces the content for a \code{index.html} file that will attempt to access a
#' provided OpenAPI Specification URL.
#'
#' @param spec_url Url to an OpenAPI specification
#' @param fonts_css Optional path or URL to a CSS stylesheet for custom fonts.
#'   RapiDoc uses system fonts by default without external network requests;
#'   when set to a value other than the legacy default \code{"./fonts.css"}, a
#'   \code{<link rel="stylesheet">} tag is included in the page \code{<head>}.
#' @param slots HTML content to include between \code{<rapi-doc>} and \code{</rapi-doc>}
#' @param ... Other options recognized by RapiDoc inside the \code{rapi-doc} tag.
#'   You can replace \code{-} by underscore in names. Legacy RapiDoc v9/v10 styling
#'   attributes (such as \code{header_color}, \code{bg_color}, \code{text_color},
#'   \code{nav_*}, \code{regular_font}, \code{mono_font}, \code{font_size}, and
#'   \code{theme = "light"}/\code{"dark"}) are automatically mapped to their
#'   RapiDoc v15 CSS custom property, \code{::part()}, or attribute equivalents.
#'   See \url{https://rapidocui.com/docs/rapidoc/reference/} for a list of available options.
#' @return large string containing the contents of \code{\link{rapidoc_index}()} with
#' the appropriate specification path changed to the \code{spec_url} value.
#' @examples
#' \dontrun{
#' if (interactive()) {
#'   slot1 <- paste0(
#'     '<img slot="logo" ',
#'     'src="https://upload.wikimedia.org/wikipedia/commons/5/53/Google_%22G%22_Logo.svg" ',
#'     'width=36px/>'
#'   )
#'   rapidoc_spec("https://petstore.swagger.io/v2/swagger.json",
#'                fonts_css = "./fonts.css",
#'                slots = c(slot1),
#'                heading_text = "Google",
#'                allow_server_selection = FALSE)
#' }
#' }
#' @export
#' @rdname rapidoc_spec
rapidoc_spec <- function(spec_url = "https://petstore.swagger.io/v2/swagger.json",
                         fonts_css = "./fonts.css",
                         slots = character(),
                         ...) {
  rapidoc_options <- list(...)
  if (length(rapidoc_options) > 0L) {
    names(rapidoc_options) <- gsub("_", "-", names(rapidoc_options))
    rapidoc_options[["spec-url"]] <- NULL
    rapidoc_options <- rapidoc_options[
      !vapply(rapidoc_options, function(x) is.null(x) || length(x) == 0L, logical(1L))
    ]
    rapidoc_options <- lapply(rapidoc_options, function(x) {
      if (is.logical(x)) {
        tolower(as.character(x))
      } else {
        x
      }
    })
  }

  translated <- translate_legacy_options(rapidoc_options)
  rapidoc_options <- translated$options
  compat_css <- translated$css

  index_file <- rapidoc_index()
  index_txt <- paste0(readLines(index_file, warn = FALSE), collapse = "\n")

  head_extra <- character()
  if (
    !is.null(fonts_css) &&
      length(fonts_css) == 1L &&
      !is.na(fonts_css) &&
      nzchar(fonts_css) &&
      !identical(fonts_css, "./fonts.css")
  ) {
    head_extra <- c(
      head_extra,
      paste0("    <link rel=\"stylesheet\" href=\"", escape_html_attr(fonts_css), "\">")
    )
  }
  if (nzchar(compat_css)) {
    head_extra <- c(
      head_extra,
      paste0("    <style>\n", compat_css, "\n    </style>")
    )
  }
  if (length(head_extra) > 0L) {
    index_txt <- sub(
      "</head>",
      paste0(paste(head_extra, collapse = "\n"), "\n  </head>"),
      index_txt,
      fixed = TRUE
    )
  }

  attr_str <- if (length(rapidoc_options) > 0L) {
    paste0(
      " ",
      paste0(names(rapidoc_options), "=\"", rapidoc_options, "\"", collapse = " ")
    )
  } else {
    ""
  }
  slots_str <- if (length(slots) > 0L) {
    paste0(slots, collapse = "\n")
  } else {
    ""
  }

  index_txt <- sub(
    "<rapi-doc[^>]*>.*?</rapi-doc>",
    paste0(
      "<rapi-doc id=\"thedoc\"", attr_str, ">",
      slots_str,
      "</rapi-doc>",
      "<script>",
      "document.addEventListener('DOMContentLoaded', () => {",
      "const docEl = document.getElementById(\"thedoc\");",
      "const specUrl = \"", spec_url, "\";",
      "docEl.setAttribute(\"spec-url\", specUrl);",
      "});</script>"
    ),
    index_txt,
    perl = TRUE
  )
  index_txt
}


plumber_docs <- function() {
  logo <- '<img slot="logo" src="./plumber.svg" width=36px style="margin-left:7px"/>'
  list(
    name = "rapidoc",
    index = function(fonts_css = "./fonts.css",
                     slots = logo,
                     heading_text = paste("Plumber", utils::packageVersion("plumber")),
                     allow_server_selection = FALSE,
                     primary_color = "#ea526f",
                     allow_authentication = FALSE,
                     layout = "column",
                     color_scheme = "system",
                     ...) {
      rapidoc::rapidoc_spec(
        spec_url = paste0(
          "\" + window.location.origin + ",
          "window.location.pathname.replace(",
          "/\\(__docs__\\\\/|__docs__\\\\/index.html\\)$/, '') + ",
          "'openapi.json' + \""
        ),
        fonts_css = fonts_css,
        slots = slots,
        heading_text = heading_text,
        allow_server_selection = allow_server_selection,
        primary_color = primary_color,
        allow_authentication = allow_authentication,
        layout = layout,
        color_scheme = color_scheme,
        ...
      )
    },
    static = function(...) {
      rapidoc::rapidoc_path()
    }
  )
}

plumber_register_docs <- function() {
  tryCatch({
    do.call(plumber::register_docs, plumber_docs())
  }, error = function(e) {
    message("Error registering rapidoc docs. Error: ", e)
    NULL
  })
}

.onLoad <- function(...) {
  setHook(packageEvent("plumber", "onLoad"), function(...) {
    plumber_register_docs()
  })
  if ("plumber" %in% loadedNamespaces()) {
    plumber_register_docs()
  }
}
