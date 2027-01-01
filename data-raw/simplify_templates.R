# Thins the backdrops only, and that restriction is the whole point.
#
# Neighbouring structures share their border vertex for vertex. Thinning each
# path on its own thins the two sides of a shared edge differently, so they
# stop meeting: thinning everything took the templates from 0 geometry
# problems to 141 overlaps of up to 6 mm2, measured with ggseg.extra's
# check_schematic_templates().
#
# Measured over the shipped set, the sharing is entirely between structures:
#
#   backdrop <-> structure      0 shared vertices
#   structure <-> structure     13411 shared vertices
#
# So the backdrops can be thinned on their own with no shared edge to break,
# and they are where the bytes are -- 52 paths holding 66.8% of them, against
# 30.7% in the 227 structure outlines. Thinning structures too needs a pass
# that simplifies each shared edge once and gives both sides the same result;
# until that exists, they are left byte-identical.
#
# Thin the template outlines
#
# Run with: source("data-raw/simplify_templates.R")
#
# The drawings carry far more vertices than their own accuracy warrants: at
# 10 SVG units to the millimetre, adjacent points are often a hundredth of a
# millimetre apart. Douglas-Peucker removes them, and because it guarantees
# no point moves further than the tolerance, the tolerance is a deviation
# budget in millimetres rather than a guess.
#
# The tolerance is not flat. A budget that is invisible on the cortex is a
# large fraction of the ventral tegmental area, which is 6 mm^2 drawn with
# about 50 points -- a flat 0.1 mm moves its area by 4%. So each shape gets a
# tolerance scaled to its own size, which leaves the small nuclei nearly
# untouched and thins the backdrop hard, where most of the bytes are.
#
# Writes to a review directory by default. Set REPLACE to TRUE to rewrite the
# shipped templates.

library(xml2)

REPLACE <- FALSE
SRC <- file.path("inst", "templates", "with-context", "filled")
OUT <- if (REPLACE) SRC else file.path("..", "schematics-simplified")

# tolerance = characteristic size / DIVISOR, so the budget is a fixed share
# of each shape rather than a fixed distance.
DIVISOR <- 100
TOL_MIN <- 0.15 # units; below this there is nothing left to gain
TOL_MAX <- 3.0 # units = 0.3 mm; the cap the cortex backdrop reaches

# A distance budget alone is not enough. A near-circular shape thinned to the
# budget becomes a visible polygon: the red nucleus came out a 17-gon, and
# although that costs only 2.3% of its area -- the polygon is inscribed, so
# area falls smoothly -- the flat edges are obvious once anyone zooms in, and
# these drawings exist to be zoomed into and traced over. So a closed ring
# keeps at least this many points whatever the budget says.
MIN_RING <- 32

source("data-raw/dp.R")

shoelace <- function(xy) {
  abs(sum(
    xy[, 1] * c(xy[-1, 2], xy[1, 2]) - c(xy[-1, 1], xy[1, 1]) * xy[, 2]
  )) /
    2
}

simplify_path <- function(d) {
  parts <- subpaths(d)
  rings <- lapply(parts, function(s) {
    n <- as.numeric(regmatches(s, gregexpr("-?[0-9.]+", s))[[1]])
    if (length(n) < 6) NULL else matrix(n, ncol = 2, byrow = TRUE)
  })
  rings <- Filter(Negate(is.null), rings)
  if (!length(rings)) {
    return(list(d = d, before = 0, after = 0, area = c(0, 0)))
  }
  # One tolerance per path, from the whole shape, so a structure's holes are
  # thinned with it rather than on their own tiny scale.
  size <- sqrt(sum(vapply(rings, shoelace, numeric(1))))
  tol <- min(TOL_MAX, max(TOL_MIN, size / DIVISOR))

  # Thin to the budget, then relax the tolerance until the ring is back above
  # the floor, so round shapes stay round.
  kept <- lapply(rings, function(xy) {
    out <- dp(xy, tol)
    t <- tol
    while (nrow(out) < min(MIN_RING, nrow(xy)) && t > 1e-4) {
      t <- t / 2
      out <- dp(xy, t)
    }
    out
  })
  list(
    d = paste(
      vapply(
        kept,
        function(xy) {
          paste0("M", paste(sprintf("%.1f", t(xy)), collapse = " "), "Z")
        },
        character(1)
      ),
      collapse = ""
    ),
    before = sum(vapply(rings, nrow, numeric(1))),
    after = sum(vapply(kept, nrow, numeric(1))),
    area = c(
      sum(vapply(rings, shoelace, numeric(1))),
      sum(vapply(kept, shoelace, numeric(1)))
    ),
    tol = tol
  )
}

roles <- read.csv(
  file.path("inst", "templates", "regions.csv"),
  colClasses = "character"
)

dir.create(OUT, recursive = TRUE, showWarnings = FALSE)
files <- list.files(SRC, pattern = "[.]svg$", full.names = TRUE)
# Measured before the loop: when REPLACE is TRUE the loop overwrites these,
# and measuring afterwards reports the new size as the old one.
before <- sum(file.size(files))
log <- list()

for (f in files) {
  svg <- read_xml(f)
  ns <- xml_ns_rename(xml_ns(svg), d1 = "svg")
  drawing <- sub("[.]svg$", "", basename(f))
  backdrops <- roles$id[roles$drawing == drawing & roles$role == "backdrop"]
  for (p in xml_find_all(svg, "//svg:path", ns)) {
    if (!xml_attr(p, "id") %in% backdrops) {
      next
    }
    r <- simplify_path(xml_attr(p, "d"))
    xml_set_attr(p, "d", r$d)
    log[[length(log) + 1]] <- data.frame(
      drawing = drawing,
      id = xml_attr(p, "id"),
      mm2 = r$area[1] / 100,
      tol_mm = r$tol / 10,
      verts_before = r$before,
      verts_after = r$after,
      area_pct = 100 * (r$area[2] / r$area[1] - 1)
    )
  }
  write_xml(svg, file.path(OUT, basename(f)))
}

log <- do.call(rbind, log)
after <- sum(file.size(list.files(OUT, pattern = "[.]svg$", full.names = TRUE)))

cat(sprintf(
  "%d templates, %d shapes\n  bytes   %.2f MB -> %.2f MB (%.0f%%)\n  vertices %d -> %d (%.0f%%)\n",
  length(files),
  nrow(log),
  before / 1e6,
  after / 1e6,
  100 * after / before,
  sum(log$verts_before),
  sum(log$verts_after),
  100 * sum(log$verts_after) / sum(log$verts_before)
))
big <- log[log$mm2 > 1, ]
cat(sprintf(
  "  area     median %+.2f%%, worst %+.2f%% (%s)\n  written to %s\n",
  median(big$area_pct),
  big$area_pct[which.max(abs(big$area_pct))],
  big$id[which.max(abs(big$area_pct))],
  OUT
))
if (!REPLACE) {
  saveRDS(log, file.path(OUT, "simplify_log.rds"))
}
