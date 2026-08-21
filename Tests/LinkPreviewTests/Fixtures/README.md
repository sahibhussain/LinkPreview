# Fixtures

`github.html`, `youtube.html`, `wikipedia.html`, `apple.html` are trimmed captures of real
pages, fetched 2026-08-21. Only `<title>`, metadata `<meta>` tags and `<link as="image">`
were kept; every retained tag is byte-for-byte as served, including attribute order,
quoting style and HTML entities. Source URLs are in `Fixtures.swift`.

`latin1.html` and `no-metadata.html` are synthetic. `latin1.html` is genuine ISO-8859-1
encoded bytes that are invalid UTF-8, which no captured page reliably provides.
