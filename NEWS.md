# rapidoc 15.0.0

- Adds support for RapiDoc 15.0.0 (uses native system fonts with zero external network requests, ships `oauth-receiver.html` and `rapidoc-min.js.LICENSE.txt`, and uses a package-owned `index.html` template loaded as an ES module).
- Preserves backward compatibility for legacy RapiDoc v9/v10 styling attributes (`header_color`, `bg_color`, `text_color`, `nav_*`, `regular_font`, `mono_font`, `font_size`, `nav_item_spacing`, `default_schema_tab = "model"`, and `theme = "light"`/`"dark"`) by translating them to their RapiDoc 15 CSS custom properties, `::part()` rules, or attribute equivalents.
- Updates `rapidoc_spec()` to load specifications via `docEl.setAttribute("spec-url", ...)` while preserving the JavaScript string-injection contract used by `plumber`, `routr`, `plumber2`, and `vetiver`.
- Fixes malformed empty attribute output when `rapidoc_spec()` is called without extra `...` options or with `NULL` options, and supports custom `fonts_css` stylesheets without causing 404 errors on the default `"./fonts.css"`.
- Sets `color_scheme = "system"` by default in Plumber docs registration so `plumber` and `vetiver` continue following OS light/dark preferences (like RapiDoc 9.3.4).
- Note: Upstream RapiDoc 15 defaults `color-scheme` to `"dark"` (for direct `rapidoc_spec()` calls) and `render-style` to `"read"` (previously `"focused"`), and loads `rapidoc-min.js` as an ES module (`type="module"`), which requires serving over HTTP(S) (e.g. via `httpuv`) rather than opening `file://` directly.

# rapidoc 9.3.4

- Adds support for RapiDoc 9.3.4


# rapidoc 9.3.3

- Adds support for RapiDoc 9.3.3.
- Note : From version 9.2, RapiDoc uses `globalThis`  (https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/globalThis). RStudio, as of July 2022, comes with Chrome 69, which does not support this feature. TLDR : The included browser within RStudio will not display your API details.

# rapidoc 9.1.3

- Adds support for RapiDoc 9.1.3

# rapidoc 9.0.0

- Adds support for RapiDoc 9.0.0


# rapidoc 8.4.3

- Adds support for RapiDoc 8.4.3


# rapidoc 8.4.2

- Adds support for RapiDoc 8.4.2


# rapidoc 8.4.0

- Adds support for RapiDoc 8.4.0


# rapidoc 8.3.0

- Adds support for RapiDoc 8.3.0


# rapidoc 8.1.2

- Adds support for RapiDoc 8.1.2


# rapidoc 8.1.1

- Adds support for RapiDoc 8.1.1
