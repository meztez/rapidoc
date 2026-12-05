test_that("rapidoc_path() and rapidoc_index() expose v15 offline assets", {
  dist_dir <- rapidoc_path()
  expect_true(dir.exists(dist_dir))

  index_file <- rapidoc_index()
  expect_true(file.exists(index_file))
  expect_equal(basename(index_file), "index.html")

  expect_true(file.exists(file.path(dist_dir, "rapidoc-min.js")))
  expect_true(file.exists(file.path(dist_dir, "rapidoc-min.js.LICENSE.txt")))
  expect_true(file.exists(file.path(dist_dir, "oauth-receiver.html")))
  expect_true(file.exists(file.path(dist_dir, "plumber.svg")))

  index_txt <- paste(readLines(index_file, warn = FALSE), collapse = "\n")
  expect_match(index_txt, '<script type="module" src="./rapidoc-min.js"></script>', fixed = TRUE)
  expect_match(index_txt, '<rapi-doc id="thedoc"', fixed = TRUE)
  expect_false(grepl("AAA-BBB", index_txt, fixed = TRUE))

  js_head <- paste(
    readLines(file.path(dist_dir, "rapidoc-min.js"), n = 10, warn = FALSE),
    collapse = "\n"
  )
  expect_match(js_head, "rapidoc v15\\.")
  js_all <- paste(readLines(file.path(dist_dir, "rapidoc-min.js"), warn = FALSE), collapse = "\n")
  expect_false(grepl("fonts.gstatic.com", js_all, fixed = TRUE))
  expect_false(grepl("fonts.googleapis.com", js_all, fixed = TRUE))
})

test_that("rapidoc_spec() handles default, empty, NULL, logical, and slot inputs cleanly", {
  html_default <- rapidoc_spec()
  expect_match(html_default, '<rapi-doc id="thedoc"></rapi-doc>', fixed = TRUE)
  expect_false(grepl('=""', html_default, fixed = TRUE))
  expect_match(
    html_default,
    'const specUrl = "https://petstore.swagger.io/v2/swagger.json";',
    fixed = TRUE
  )
  expect_match(html_default, 'docEl.setAttribute("spec-url", specUrl);', fixed = TRUE)
  expect_false(grepl("docEl.specUrl", html_default, fixed = TRUE))
  expect_false(grepl("fonts.css", html_default, fixed = TRUE))
  expect_false(grepl("<style>", html_default, fixed = TRUE))

  html_opts <- rapidoc_spec(
    spec_url = "./openapi.json",
    slots = c('<img slot="logo" src="./logo.svg"/>', '<div slot="footer">Hi</div>'),
    heading_text = "My API",
    allow_try = FALSE,
    show_info = TRUE,
    spec_url_ignored = NULL,
    `spec-url` = "https://should-be-dropped.example/spec.json",
    empty_opt = character()
  )
  expect_match(html_opts, 'heading-text="My API"', fixed = TRUE)
  expect_match(html_opts, 'allow-try="false"', fixed = TRUE)
  expect_match(html_opts, 'show-info="true"', fixed = TRUE)
  expect_false(grepl("spec-url-ignored", html_opts, fixed = TRUE))
  expect_false(grepl("should-be-dropped", html_opts, fixed = TRUE))
  expect_false(grepl("empty-opt", html_opts, fixed = TRUE))
  expect_match(html_opts, '<img slot="logo" src="./logo.svg"/>', fixed = TRUE)
  expect_match(html_opts, '<div slot="footer">Hi</div>', fixed = TRUE)
})

test_that("rapidoc_spec() handles fonts_css without 404 on legacy default", {
  expect_false(grepl("<link", rapidoc_spec(fonts_css = "./fonts.css"), fixed = TRUE))
  expect_false(grepl("<link", rapidoc_spec(fonts_css = NULL), fixed = TRUE))
  expect_false(grepl("<link", rapidoc_spec(fonts_css = ""), fixed = TRUE))

  html_custom_font <- rapidoc_spec(fonts_css = "./custom-fonts.css?v=1&display=swap")
  expect_match(
    html_custom_font,
    '<link rel="stylesheet" href="./custom-fonts.css?v=1&amp;display=swap">',
    fixed = TRUE
  )
})

test_that("plumber docs contract works with JS spec_url expression", {
  docs <- rapidoc:::plumber_docs()
  expect_equal(docs$name, "rapidoc")
  expect_equal(docs$static(), rapidoc_path())

  html <- docs$index(heading_text = "Plumber 1.2.0")
  expected_plumber_js <- paste0(
    'const specUrl = "" + window.location.origin + ',
    "window.location.pathname.replace(/(__docs__\\/|__docs__\\/index.html)$/, '') + ",
    '\'openapi.json\' + "";'
  )
  expect_match(html, expected_plumber_js, fixed = TRUE)
  expect_match(html, 'docEl.setAttribute("spec-url", specUrl);', fixed = TRUE)
  expect_match(html, '<img slot="logo" src="./plumber.svg"', fixed = TRUE)
  expect_match(html, 'heading-text="Plumber 1.2.0"', fixed = TRUE)
  expect_match(html, 'primary-color="#ea526f"', fixed = TRUE)
  expect_match(html, 'allow-server-selection="false"', fixed = TRUE)
  expect_match(html, 'allow-authentication="false"', fixed = TRUE)
  expect_match(html, 'layout="column"', fixed = TRUE)
  expect_match(html, 'color-scheme="system"', fixed = TRUE)
  expect_false(grepl("fonts.css", html, fixed = TRUE))

  # Legacy theme/bg_color overrides plumber_docs()'s default color_scheme = "system"
  html_plumber_light <- docs$index(heading_text = "Plumber 1.2.0", theme = "light")
  expect_match(html_plumber_light, 'color-scheme="light"', fixed = TRUE)
  expect_false(grepl('color-scheme="system"', html_plumber_light, fixed = TRUE))

  html_plumber_bg_light <- docs$index(heading_text = "Plumber 1.2.0", bg_color = "#00DE9C")
  expect_match(html_plumber_bg_light, 'color-scheme="light"', fixed = TRUE)

  html_plumber_bg_dark <- docs$index(heading_text = "Plumber 1.2.0", bg_color = "#212121")
  expect_match(html_plumber_bg_dark, 'color-scheme="dark"', fixed = TRUE)

  # Explicit color_scheme is not overridden by legacy bg_color
  html_plumber_explicit <- docs$index(
    heading_text = "Plumber 1.2.0",
    color_scheme = "dark",
    bg_color = "#00DE9C"
  )
  expect_match(html_plumber_explicit, 'color-scheme="dark"', fixed = TRUE)
})

test_that("routr openapi_route() JS-injection contract works cleanly", {
  rel_spec <- paste0(
    '(new URL("../openapi.json", ',
    "window.location.origin + window.location.pathname)).toString()"
  )
  html <- rapidoc_spec(paste0('" + ', rel_spec, ' + "'))

  expected_routr_js <- paste0(
    'const specUrl = "" + (new URL("../openapi.json", ',
    'window.location.origin + window.location.pathname)).toString() + "";'
  )
  expect_match(html, expected_routr_js, fixed = TRUE)
  expect_match(html, 'docEl.setAttribute("spec-url", specUrl);', fixed = TRUE)
  expect_match(html, '<rapi-doc id="thedoc"></rapi-doc>', fixed = TRUE)
})

test_that("plumber2 default DOC_ARGS via routr contract maps bg_color and text_color", {
  rel_spec <- paste0(
    '(new URL("../openapi.json", ',
    "window.location.origin + window.location.pathname)).toString()"
  )
  html <- rapidoc_spec(
    paste0('" + ', rel_spec, ' + "'),
    slots = '<img slot="logo" src="./logo.svg" width=36px style="margin-left:7px"/>',
    heading_text = "plumber2 0.2.0",
    primary_color = "#FF81D2",
    text_color = "#B4FFE4",
    bg_color = "#212121"
  )

  expect_match(html, 'heading-text="plumber2 0.2.0"', fixed = TRUE)
  expect_match(html, 'primary-color="#FF81D2"', fixed = TRUE)
  expect_match(html, '<img slot="logo" src="./logo.svg"', fixed = TRUE)
  expect_false(grepl("bg-color=", html, fixed = TRUE))
  expect_false(grepl("text-color=", html, fixed = TRUE))
  expect_false(grepl('color-scheme="light"', html, fixed = TRUE))
  expect_match(html, "--background: #212121;", fixed = TRUE)
  expect_match(html, "--sidebar: #212121;", fixed = TRUE)
  expect_match(html, "--foreground: #B4FFE4;", fixed = TRUE)
  expect_match(html, "--heading-color: #B4FFE4;", fixed = TRUE)
  expect_match(html, "--sidebar-foreground: #B4FFE4;", fixed = TRUE)
})

test_that("vetiver pr_set_docs() contract maps header_color with contrast-aware text", {
  docs <- rapidoc:::plumber_docs()
  vetiver_logo <- paste0(
    '<img slot="logo" src="../logo/vetiver.png"\n',
    '         width=55px style="margin-left:7px"/>'
  )
  html <- docs$index(
    slots = vetiver_logo,
    heading_text = "vetiver 0.2.8",
    header_color = "#F2C6AC",
    primary_color = "#8C2D2D"
  )

  expect_match(html, 'heading-text="vetiver 0.2.8"', fixed = TRUE)
  expect_match(html, 'primary-color="#8C2D2D"', fixed = TRUE)
  expect_match(html, 'src="../logo/vetiver.png"', fixed = TRUE)
  expect_false(grepl("header-color=", html, fixed = TRUE))
  expect_match(
    html,
    "rapi-doc#thedoc::part(section-header) { background: #F2C6AC; color: #111111; }",
    fixed = TRUE
  )
  expect_match(html, "rapi-doc#thedoc::part(textbox-spec-url)", fixed = TRUE)
})

test_that("legacy v9/v10 styling options translate cleanly without breaking native v15 options", {
  # Dark header color gets white foreground
  html_dark_hdr <- rapidoc_spec(header_color = "#161b22")
  expect_match(
    html_dark_hdr,
    "rapi-doc#thedoc::part(section-header) { background: #161b22; color: #ffffff; }",
    fixed = TRUE
  )

  # Non-hex CSS header color sets background without failing
  html_named_hdr <- rapidoc_spec(header_color = "rebeccapurple")
  expect_match(
    html_named_hdr,
    "rapi-doc#thedoc::part(section-header) { background: rebeccapurple; }",
    fixed = TRUE
  )

  # Light bg_color infers color-scheme="light" when unset, unless explicitly dark
  html_light_bg <- rapidoc_spec(bg_color = "#00DE9C")
  expect_match(html_light_bg, 'color-scheme="light"', fixed = TRUE)
  expect_match(html_light_bg, "--background: #00DE9C;", fixed = TRUE)

  html_light_bg_explicit_dark <- rapidoc_spec(bg_color = "#00DE9C", color_scheme = "dark")
  expect_match(html_light_bg_explicit_dark, 'color-scheme="dark"', fixed = TRUE)

  # Legacy theme="light"/"dark" -> color-scheme; v15 native theme preserved
  html_legacy_theme <- rapidoc_spec(theme = "light")
  expect_match(html_legacy_theme, 'color-scheme="light"', fixed = TRUE)
  expect_false(grepl('theme="light"', html_legacy_theme, fixed = TRUE))

  html_v15_theme <- rapidoc_spec(theme = "cobalt", color_scheme = "light", radius = "md")
  expect_match(html_v15_theme, 'theme="cobalt"', fixed = TRUE)
  expect_match(html_v15_theme, 'color-scheme="light"', fixed = TRUE)
  expect_match(html_v15_theme, 'radius="md"', fixed = TRUE)

  # Navigation, font, spacing, schema tab, and mcp mappings
  html_misc <- rapidoc_spec(
    nav_bg_color = "#0f172a",
    nav_text_color = "#94a3b8",
    nav_hover_bg_color = "#1e293b",
    nav_hover_text_color = "#ffffff",
    nav_accent_color = "#3b82f6",
    nav_item_spacing = "relaxed",
    regular_font = "'Inter', sans-serif",
    mono_font = "'JetBrains Mono', monospace",
    font_size = "large",
    default_schema_tab = "model",
    mcp = "none"
  )
  expect_match(html_misc, "--sidebar: #0f172a;", fixed = TRUE)
  expect_match(html_misc, "--sidebar-foreground: #94a3b8;", fixed = TRUE)
  expect_match(html_misc, "--sidebar-accent: #1e293b;", fixed = TRUE)
  expect_match(html_misc, "--sidebar-accent-foreground: #ffffff;", fixed = TRUE)
  expect_match(html_misc, "--sidebar-primary: #3b82f6;", fixed = TRUE)
  expect_match(html_misc, "--sidebar-item-padding: 0.5rem 0.625rem;", fixed = TRUE)
  expect_match(html_misc, "--font-sans: 'Inter', sans-serif;", fixed = TRUE)
  expect_match(html_misc, "--font-mono: 'JetBrains Mono', monospace;", fixed = TRUE)
  expect_match(html_misc, 'scale="lg"', fixed = TRUE)
  expect_match(html_misc, 'default-schema-tab="schema"', fixed = TRUE)
  expect_match(html_misc, 'mcp="false"', fixed = TRUE)

  # Sanitization prevents style tag breakout
  html_sanitized <- rapidoc_spec(header_color = "#ffffff; }</style><script>alert(1)</script>")
  expect_false(grepl("</style><script>", html_sanitized, fixed = TRUE))
})

test_that("plumber docs registration succeeds when plumber is installed", {
  skip_if_not_installed("plumber")
  rapidoc:::plumber_register_docs()
  expect_true("rapidoc" %in% plumber::registered_docs())
})
