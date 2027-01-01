# DO NOT RUN THIS ON THE SHIPPED TEMPLATES. It thins every path on its own,
# and neighbouring structures share their border vertex for vertex, so the
# two sides of a shared edge are thinned differently and no longer meet.
# Measured against ggseg.extra's check_schematic_templates(): the templates
# go from 0 geometry problems to 141 overlaps, up to 6 mm2. The drawings are
# schematic, but "coloured parts must not overlap" is a contract the
# templates are checked against, and this breaks it everywhere.
#
# Thinning them is still worth having -- it is an eighth of the bytes with no
# visible change of shape -- but it has to simplify each shared edge once and
# give both sides the same result, rather than each ring independently.
#
# data-raw/make_preview.R thins the same way and is fine: its output is a
# picture, with no geometry contract to keep.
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

dir.create(OUT, recursive = TRUE, showWarnings = FALSE)
files <- list.files(SRC, pattern = "[.]svg$", full.names = TRUE)
# Measured before the loop: when REPLACE is TRUE the loop overwrites these,
# and measuring afterwards reports the new size as the old one.
before <- sum(file.size(files))
log <- list()

for (f in files) {
  svg <- read_xml(f)
  ns <- xml_ns_rename(xml_ns(svg), d1 = "svg")
  for (p in xml_find_all(svg, "//svg:path", ns)) {
    r <- simplify_path(xml_attr(p, "d"))
    xml_set_attr(p, "d", r$d)
    log[[length(log) + 1]] <- data.frame(
      drawing = sub("[.]svg$", "", basename(f)),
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
saveRDS(log, file.path(OUT, "simplify_log.rds"))
