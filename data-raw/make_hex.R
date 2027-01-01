# Generate the hex logo for ggseg.schematics
#
# Run with: source("data-raw/make_hex.R")
#
# Concept: the package is schematic drawings of deep structures, so the logo
# is one of its own drawings. Every other core logo shows cortex -- a surface,
# a mesh, a network -- and this one shows what sits underneath: the basal
# ganglia in lateral projection, against the cortical silhouette that locates
# them. Nothing is drawn by hand; the paths come out of the shipped template.
#
# The frame is the ggsegverse core tier, measured off the logos that already
# ship rather than reinvented: a regular pointy-top hexagon on teal-dark, one
# inset line at 0.9% of the width, and a Nelphim wordmark.

library(xml2)

stopifnot(requireNamespace("xml2", quietly = TRUE))

# ── Frame, from the shipped core logos ───────────────────────────────
HEX <- "485.0,0.0 969.9,280.0 969.9,840.0 485.0,1120.0 -0.0,840.0 0.0,280.0"
INSET <- "485.0,25.2 948.1,292.6 948.1,827.4 485.0,1094.8 21.8,827.4 21.8,292.6"
GROUND <- "#29393e" # brand teal-dark
LINE <- "#a8c5cb" # brand teal-light
WORD <- "#f2f0ef" # brand white
INSET_W <- 8.729536070147143
WORD_Y <- 862.4
WORD_SIZE <- 70.1

# Family motif palette, shared with the other core logos: muted brand tints,
# one per structure, paired sides sharing a colour the way an atlas palette
# does.
FAMILY <- c(
  "#4b826a",
  "#7397ae",
  "#8369a6",
  "#a96c6d",
  "#59997b",
  "#608093",
  "#7c649e",
  "#c2999a",
  "#67a286",
  "#67889c",
  "#b7a8cb",
  "#94c0ac",
  "#979cc2"
)
CONTEXT_FILL <- "#37474d" # a shade up from the ground, so it reads as backdrop

# The axial white-matter slice, because it is the drawing that shows what
# this package is for: one outline per structure, both hemispheres, at MNI
# position. Every other core logo is cortex seen from outside -- a surface, a
# mesh, a network -- and this is the only one that cuts through.
#
# The basal-ganglia drawings were the obvious first choice and were tried
# first; with three structures against a whole cortex outline they read as a
# brain with a few specks in it, and zoomed in far enough to fix that the
# cortex became scratches around the rim.
drawing <- "white-matter_axial_z10"
src <- system.file(
  "templates",
  "with-context",
  "filled",
  paste0(drawing, ".svg"),
  package = "ggseg.schematics"
)
if (!nzchar(src)) {
  src <- file.path(
    "inst",
    "templates",
    "with-context",
    "filled",
    paste0(drawing, ".svg")
  )
}
stopifnot(file.exists(src))

svg <- read_xml(src)
ns <- xml_ns_rename(xml_ns(svg), d1 = "svg")
box <- as.numeric(strsplit(xml_attr(svg, "viewBox"), "\\s+")[[1]])
paths <- xml_find_all(svg, "//svg:path", ns)

# Fit the whole drawing -- context included -- inside the inset line, above
# the wordmark. Scaling by eye put the slice through the border, because the
# hexagon narrows towards the top and a box that clears the waist does not
# clear the shoulders. So the fit is computed: the drawing is centred on the
# waist and the scale is the largest one that keeps all four corners of its
# bounding box inside the inner hexagon.
#
# Inset hexagon, read off the shipped core logos: centre, half-width,
# half-height. A pointy-top regular hexagon contains (x, y) when
# |y| <= b * (1 - |x| / (2a)).
HEX_CX <- 485
HEX_CY <- 560
HEX_A <- 463.1
HEX_B <- 534.8
WORD_TOP <- 800 # the wordmark's cap line; the drawing stays above it

inside_hex <- function(x, y) {
  dx <- abs(x - HEX_CX)
  dy <- abs(y - HEX_CY)
  dx <= HEX_A & dy <= HEX_B * (1 - dx / (2 * HEX_A))
}

# Inkscape reports in the SVG's user units, so carry the query back into
# viewBox units before using it in a transform.
query_box <- function(file, id) {
  out <- system2(
    "inkscape",
    c(
      paste0("--query-id=", id),
      "--query-x",
      "--query-y",
      "--query-width",
      "--query-height",
      shQuote(file)
    ),
    stdout = TRUE,
    stderr = FALSE
  )
  as.numeric(out)
}

all_ids <- vapply(paths, function(p) xml_attr(p, "id"), character(1))
boxes <- lapply(all_ids, function(id) query_box(src, id))
user_w <- as.numeric(xml_attr(svg, "width"))
user_h <- as.numeric(xml_attr(svg, "height"))
to_vb_x <- box[3] / user_w
to_vb_y <- box[4] / user_h

x0 <- min(vapply(boxes, function(b) b[1], numeric(1))) * to_vb_x + box[1]
x1 <- max(vapply(boxes, function(b) b[1] + b[3], numeric(1))) * to_vb_x + box[1]
y0 <- min(vapply(boxes, function(b) b[2], numeric(1))) * to_vb_y + box[2]
y1 <- max(vapply(boxes, function(b) b[2] + b[4], numeric(1))) * to_vb_y + box[2]
cx <- (x0 + x1) / 2
cy <- (y0 + y1) / 2
w <- x1 - x0
h <- y1 - y0

# Centre on the waist, then drop the centre if the drawing would otherwise
# run into the wordmark.
place <- function(scale) {
  half_h <- h * scale / 2
  centre_y <- min(HEX_CY, WORD_TOP - half_h)
  corners_x <- c(-1, 1, -1, 1) * (w * scale / 2) + HEX_CX
  corners_y <- c(-1, -1, 1, 1) * half_h + centre_y
  list(
    ok = all(inside_hex(corners_x, corners_y)) && centre_y + half_h <= WORD_TOP,
    centre_y = centre_y
  )
}

lo <- 0
hi <- 3
for (i in 1:60) {
  mid <- (lo + hi) / 2
  if (place(mid)$ok) lo <- mid else hi <- mid
}
scale <- lo * 0.97 # a hair of air, so the outline never kisses the line

# The fit above is deliberately conservative: it keeps the drawing's *bounding
# box* inside the hexagon, and an axial slice is roughly elliptical, so its
# bbox corners are empty. That leaves the slice sitting lower than it needs
# to. This lifts it by eye to balance the air above it against the gap down
# to the wordmark -- the corners then fall outside the inset line and the
# outline still does not, which is the thing that matters.
NUDGE_Y <- -40

tx <- HEX_CX - cx * scale
ty <- place(scale)$centre_y - cy * scale + NUDGE_Y

structure_names <- vapply(
  Filter(function(p) !startsWith(xml_attr(p, "id"), "context_"), paths),
  function(p) xml_attr(p, "data-structure"),
  character(1)
)

parts <- vapply(
  paths,
  function(p) {
    id <- xml_attr(p, "id")
    structure_name <- xml_attr(p, "data-structure")
    fill <- if (startsWith(id, "context_")) {
      CONTEXT_FILL
    } else {
      # Left and right of one structure take the same colour.
      FAMILY[[
        (match(structure_name, sort(unique(structure_names))) - 1L) %%
          length(FAMILY) +
          1L
      ]]
    }
    sprintf(
      '<path d="%s" fill="%s" fill-rule="evenodd" stroke="%s" stroke-width="%s" stroke-linejoin="round"></path>',
      xml_attr(p, "d"),
      fill,
      LINE,
      6
    )
  },
  character(1)
)

out <- sprintf(
  '<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="-30.2 -28.0 1030.3 1176.0" width="1030.3" height="1176.0">
<title>ggseg.schematics</title>

<defs><clipPath id="hexclip"><polygon points="%s"></polygon></clipPath></defs>
<polygon points="%s" fill="%s"></polygon>
<g clip-path="url(#hexclip)"><g transform="translate(%s,%s) scale(%s)">
%s
</g></g>
<polygon points="%s" fill="none" stroke="%s" stroke-width="%s"></polygon>
<text x="485.0" y="%s" text-anchor="middle" font-family="Nelphim" font-size="%s" fill="%s">ggseg.schematics</text>
</svg>
',
  HEX,
  HEX,
  GROUND,
  format(tx, digits = 8),
  format(ty, digits = 8),
  format(scale, digits = 8),
  paste(parts, collapse = "\n"),
  INSET,
  LINE,
  INSET_W,
  WORD_Y,
  WORD_SIZE,
  WORD
)

dir.create("man/figures", recursive = TRUE, showWarnings = FALSE)
writeLines(out, "man/figures/logo.svg")

# PNG at the same size the other core logos ship. magick renders the SVG
# through rsvg when it is available and falls back to its own reader, which
# drops the Nelphim wordmark; Inkscape is used instead when it is installed,
# because the wordmark is the one element that must survive.
png <- "man/figures/logo.png"
if (nzchar(Sys.which("inkscape"))) {
  system2(
    "inkscape",
    c(
      "man/figures/logo.svg",
      "--export-type=png",
      paste0("--export-filename=", png),
      "--export-width=1030"
    )
  )
} else {
  magick::image_write(
    magick::image_read_svg("man/figures/logo.svg", width = 1030),
    png
  )
}

cat("wrote man/figures/logo.svg and logo.png\n")
