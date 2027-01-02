# Build the template overview figure for the README
#
# Run with: source("data-raw/make_preview.R")
#
# One cell per drawing: the whole drawing with a box round the structures it
# is for, and beside it that box enlarged. The drawings already carry their
# own colours and their grey context, so nothing is styled here -- this only
# frames them.
#
# The output is SVG, assembled from the templates' own path data. That is not
# only smaller than a raster of the same thing, it removes the problem: there
# is no resolution to pick, nothing to downsample, and the colours are the
# source values rather than whatever survives quantisation. It also needs no
# renderer, so the README workflow can run this on a stock runner.
#
# Each drawing appears twice in a cell, whole and enlarged. Its paths are
# written once into <defs> and pointed at twice, which halves the file: the
# rendered picture is identical to the pixel.
#
# The context outlines carry far more detail than a panel this size can show
# -- they are 69% of the bytes in the templates -- so every path is thinned
# with Douglas-Peucker first. At the tolerance used, which is under a fifth
# of a percent of a drawing's width, the result is indistinguishable from the
# original at panel size and about an eighth of the bytes.
#
# The paths in these templates are absolute polygons -- only M, L and Z -- so
# they can be thinned by treating them as polylines. Anything with curves
# would need a real path parser, and this would have to be revisited.

library(xml2)

PANEL <- 300 # units, each of the two panels in a cell
TITLE_H <- 30 # units, the band above them
GAP <- 16 # units, between cells
TOL <- 1.5 # Douglas-Peucker tolerance, in drawing units
PAD <- 0.12 # of the structures' box, added round the enlargement
BOX <- "#c0392b"
INK <- "#1a2a2e"
COLS <- 2

tpl_dir <- file.path("inst", "templates", "with-context", "filled")
drawings <- sort(sub("[.]svg$", "", list.files(tpl_dir, pattern = "[.]svg$")))

# Douglas-Peucker on one polyline, iteratively so deep paths cannot blow the
# stack.
dp <- function(xy, tol) {
  n <- nrow(xy)
  if (n < 3) {
    return(xy)
  }
  keep <- logical(n)
  keep[c(1, n)] <- TRUE
  todo <- list(c(1, n))
  while (length(todo)) {
    seg <- todo[[length(todo)]]
    todo[[length(todo)]] <- NULL
    i <- seg[1]
    j <- seg[2]
    if (j - i < 2) {
      next
    }
    p <- xy[i, ]
    d <- xy[j, ] - p
    len <- sqrt(sum(d^2))
    idx <- (i + 1):(j - 1)
    pts <- xy[idx, , drop = FALSE]
    dist <- if (len == 0) {
      sqrt(rowSums(sweep(pts, 2, p)^2))
    } else {
      abs(d[1] * (p[2] - pts[, 2]) - (p[1] - pts[, 1]) * d[2]) / len
    }
    k <- which.max(dist)
    if (dist[k] > tol) {
      m <- idx[k]
      keep[m] <- TRUE
      todo[[length(todo) + 1]] <- c(i, m)
      todo[[length(todo) + 1]] <- c(m, j)
    }
  }
  xy[keep, , drop = FALSE]
}

subpaths <- function(d) {
  if (grepl("[CcSsQqTtAaHhVv]", d)) {
    stop("path has curves; it cannot be treated as a polyline")
  }
  parts <- strsplit(d, "M", fixed = TRUE)[[1]]
  parts[nzchar(trimws(parts))]
}

thin <- function(d, tol) {
  out <- vapply(
    subpaths(d),
    function(s) {
      n <- as.numeric(regmatches(s, gregexpr("-?[0-9.]+", s))[[1]])
      if (length(n) < 6) {
        return("")
      }
      xy <- dp(matrix(n, ncol = 2, byrow = TRUE), tol)
      paste0("M", paste(sprintf("%.1f", t(xy)), collapse = " "), "Z")
    },
    character(1)
  )
  paste(out[nzchar(out)], collapse = "")
}

extent <- function(d) {
  n <- as.numeric(regmatches(d, gregexpr("-?[0-9.]+", d))[[1]])
  xy <- matrix(n, ncol = 2, byrow = TRUE)
  c(min(xy[, 1]), min(xy[, 2]), max(xy[, 1]), max(xy[, 2]))
}

esc <- function(x) {
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  gsub("<", "&lt;", x, fixed = TRUE)
}

cell_for <- function(drawing, i) {
  file <- file.path(tpl_dir, paste0(drawing, ".svg"))
  svg <- read_xml(file)
  ns <- xml_ns_rename(xml_ns(svg), d1 = "svg")
  vb <- as.numeric(strsplit(xml_attr(svg, "viewBox"), "\\s+")[[1]])

  nodes <- xml_find_all(svg, "//svg:path", ns)
  ids <- vapply(nodes, function(p) xml_attr(p, "id"), character(1))
  ds <- lapply(nodes, function(p) thin(xml_attr(p, "d"), TOL))
  fills <- vapply(
    nodes,
    function(p) xml_attr(p, "fill") %||% "#cdcdcd",
    character(1)
  )
  rules <- vapply(
    nodes,
    function(p) xml_attr(p, "fill-rule") %||% "nonzero",
    character(1)
  )

  body <- paste(
    vapply(
      seq_along(ds),
      function(k) {
        sprintf(
          '<path d="%s" fill="%s" fill-rule="%s"/>',
          ds[[k]],
          fills[k],
          rules[k]
        )
      },
      character(1)
    ),
    collapse = ""
  )

  struct <- !startsWith(ids, "context_")
  stopifnot(any(struct))
  ext <- vapply(ds[struct], extent, numeric(4))
  x0 <- min(ext[1, ])
  y0 <- min(ext[2, ])
  x1 <- max(ext[3, ])
  y1 <- max(ext[4, ])
  mx <- (x1 - x0) * PAD
  my <- (y1 - y0) * PAD
  zx0 <- x0 - mx
  zy0 <- y0 - my
  zx1 <- x1 + mx
  zy1 <- y1 + my

  place <- function(bx0, by0, bx1, by1) {
    s <- min(PANEL / (bx1 - bx0), PANEL / (by1 - by0))
    list(
      s = s,
      tx = PANEL / 2 - ((bx0 + bx1) / 2) * s,
      ty = PANEL / 2 - ((by0 + by1) / 2) * s
    )
  }
  whole <- place(vb[1], vb[2], vb[1] + vb[3], vb[2] + vb[4])
  zoom <- place(zx0, zy0, zx1, zy1)

  cid <- function(side) sprintf("c%d%s", i, side)
  did <- sprintf("d%d", i)
  cell <- sprintf(
    paste0(
      '<g transform="translate(%s,%s)">',
      '<text x="%s" y="%s" text-anchor="middle" class="t">%s</text>',
      '<g transform="translate(0,%s)">',
      '<g clip-path="url(#%s)"><g transform="translate(%s,%s) scale(%s)"><use href="#%s" xlink:href="#%s"/></g></g>',
      '<rect x="%s" y="%s" width="%s" height="%s" fill="none" stroke="%s" stroke-width="2"/>',
      '<g clip-path="url(#%s)"><g transform="translate(%s,%s) scale(%s)"><use href="#%s" xlink:href="#%s"/></g></g>',
      "</g></g>"
    ),
    fmt((i - 1) %% COLS * (2 * PANEL + GAP)),
    fmt(((i - 1) %/% COLS) * (PANEL + TITLE_H + GAP)),
    fmt(PANEL),
    fmt(TITLE_H - 10),
    esc(drawing),
    fmt(TITLE_H),
    cid("a"),
    fmt(whole$tx),
    fmt(whole$ty),
    fmt(whole$s),
    did,
    did,
    fmt(whole$tx + zx0 * whole$s),
    fmt(whole$ty + zy0 * whole$s),
    fmt((zx1 - zx0) * whole$s),
    fmt((zy1 - zy0) * whole$s),
    BOX,
    cid("b"),
    fmt(zoom$tx + PANEL + GAP),
    fmt(zoom$ty),
    fmt(zoom$s),
    did,
    did
  )
  list(def = sprintf('<g id="%s">%s</g>', did, body), cell = cell)
}

fmt <- function(x) formatC(x, format = "f", digits = 1)

clips <- paste(
  vapply(
    seq_along(drawings),
    function(i) {
      sprintf(
        paste0(
          '<clipPath id="c%da"><rect x="0" y="0" width="%s" height="%s"/></clipPath>',
          '<clipPath id="c%db"><rect x="%s" y="0" width="%s" height="%s"/></clipPath>'
        ),
        i,
        fmt(PANEL),
        fmt(PANEL),
        i,
        fmt(PANEL + GAP),
        fmt(PANEL),
        fmt(PANEL)
      )
    },
    character(1)
  ),
  collapse = ""
)

built <- lapply(seq_along(drawings), function(i) {
  message("  ", drawings[i])
  cell_for(drawings[i], i)
})
cells <- vapply(built, function(x) x$cell, character(1))
defs <- vapply(built, function(x) x$def, character(1))

rows <- ceiling(length(drawings) / COLS)
W <- COLS * (2 * PANEL + GAP) - GAP
H <- rows * (PANEL + TITLE_H + GAP) - GAP

out <- sprintf(
  paste0(
    '<svg xmlns="http://www.w3.org/2000/svg" ',
    'xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 %s %s" ',
    'width="%s" height="%s">',
    '<style>.t{font:700 17px sans-serif;fill:%s}</style>',
    '<rect width="100%%" height="100%%" fill="#ffffff"/>',
    "<defs>%s</defs>%s</svg>\n"
  ),
  fmt(W),
  fmt(H),
  fmt(W),
  fmt(H),
  INK,
  paste0(clips, paste(defs, collapse = "")),
  paste(cells, collapse = "")
)

dir.create("man/figures", recursive = TRUE, showWarnings = FALSE)
writeLines(out, "man/figures/templates.svg")
cat(sprintf(
  "wrote man/figures/templates.svg: %d drawings, %.0fx%.0f, %.2f MB\n",
  length(drawings),
  W,
  H,
  file.size("man/figures/templates.svg") / 1e6
))
