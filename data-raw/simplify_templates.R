# Thin the template outlines, preserving shared borders
#
# Run with: source("data-raw/simplify_templates.R")
#
# The drawings carry far more vertices than their own accuracy warrants: at
# 10 SVG units to the millimetre, adjacent points are often a hundredth of a
# millimetre apart. Douglas-Peucker removes them, and because it guarantees
# no point moves further than the tolerance, the tolerance is a deviation
# budget in millimetres rather than a guess.
#
# Thinning each ring on its own is what must not happen. Neighbouring
# structures share their border vertex for vertex -- 13411 shared vertices
# across the set -- so the two sides of a shared edge thin differently and
# stop meeting: that took the templates from 0 geometry problems to 141
# overlaps of up to 6 mm2, measured with ggseg.extra's
# check_schematic_templates(). data-raw/arcs.R cuts the rings at the points
# where the sharing changes, so each shared border is thinned once and both
# sides get the same result.
#
# The tolerance is not flat. A budget that is invisible on the cortex is a
# large fraction of the ventral tegmental area, which is 6 mm^2 drawn with
# about 50 points -- a flat 0.1 mm moves its area by 4%. So each shape gets a
# tolerance scaled to its own size, which leaves the small nuclei nearly
# untouched and thins the backdrop hard, where most of the bytes are. An arc
# two structures share takes the smaller of their budgets.
#
# Reads the drawings as made, not the shipped templates, so that re-running
# it is idempotent rather than thinning what was already thinned.
#
# Writes to a review directory by default. Set REPLACE to TRUE to rewrite the
# shipped templates.

library(xml2)

REPLACE <- FALSE
SRC <- file.path(
  "..",
  "schematics-templates-original",
  "with-context",
  "filled"
)
OUT <- if (REPLACE) {
  file.path("inst", "templates", "with-context", "filled")
} else {
  file.path("..", "schematics-simplified")
}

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

# How close another structure has to be for an unshared arc to be thinned
# cautiously rather than by its own budget. Units; 2 is 0.2 mm.
NEAR <- 2

# The drawings are stored to a hundredth of a unit, a thousandth of a
# millimetre. Nothing here is drawn to anything like that, and inst/ ships in
# the package tarball, so they are written back at a tenth of a unit.
COORD_DIGITS <- 1L
COORD <- paste0("%.", COORD_DIGITS, "f")

source("data-raw/dp.R")
source("data-raw/arcs.R")

shoelace <- function(xy) {
  abs(sum(
    xy[, 1] * c(xy[-1, 2], xy[1, 2]) - c(xy[-1, 1], xy[1, 1]) * xy[, 2]
  )) /
    2
}

# Some rings repeat their first vertex at the end and some do not. Left as
# found, the repeat lands at a different place in each ring once a shared run
# wraps the seam, so the two sides of that border stop matching. Dropping it
# costs nothing: emit() closes the ring with Z.
as_ring <- function(s) {
  n <- as.numeric(regmatches(s, gregexpr("-?[0-9.]+", s))[[1]])
  if (length(n) < 6) {
    return(NULL)
  }
  # Round to the precision everything is written back at, before anything
  # looks at which vertices are shared. Structures that meet are drawn to
  # within a hundredth of a unit of each other rather than exactly on each
  # other, and a vertex that misses its neighbour by that much splits the
  # shared border into two arcs that then thin apart. Rounding first makes
  # those vertices genuinely equal, and since it is the precision the file is
  # written at, it moves nothing that survives the write anyway.
  xy <- round(matrix(n, ncol = 2, byrow = TRUE), COORD_DIGITS)
  dup <- c(FALSE, xy[-1, 1] == xy[-nrow(xy), 1] & xy[-1, 2] == xy[-nrow(xy), 2])
  xy <- xy[!dup, , drop = FALSE]
  while (nrow(xy) > 1 && all(xy[1, ] == xy[nrow(xy), ])) {
    xy <- xy[-nrow(xy), , drop = FALSE]
  }
  xy
}

emit <- function(xy) {
  paste0("M", paste(sprintf(COORD, t(xy)), collapse = " "), "Z")
}

simplify_drawing <- function(svg, ns) {
  paths <- xml_find_all(svg, "//svg:path", ns)

  # Every ring in the drawing, remembered by the path it came from.
  rings <- list()
  owner_path <- integer()
  for (i in seq_along(paths)) {
    for (s in subpaths(xml_attr(paths[[i]], "d"))) {
      xy <- as_ring(s)
      if (!is.null(xy)) {
        rings[[length(rings) + 1]] <- xy
        owner_path <- c(owner_path, i)
      }
    }
  }
  if (!length(rings)) {
    return(NULL)
  }

  # One budget per path, from the whole shape, so a structure's holes are
  # thinned with it rather than on their own tiny scale.
  path_tol <- vapply(
    seq_along(paths),
    function(i) {
      own <- rings[owner_path == i]
      if (!length(own)) {
        return(TOL_MAX)
      }
      size <- sqrt(sum(vapply(own, shoelace, numeric(1))))
      min(TOL_MAX, max(TOL_MIN, size / DIVISOR))
    },
    numeric(1)
  )
  ring_tol <- path_tol[owner_path]

  owners <- owner_map(rings)
  pieces <- lapply(rings, ring_arcs, owners = owners)

  # Collect the distinct arcs. A shared arc takes the smaller budget of the
  # rings that use it, and is simplified once.
  keys <- lapply(pieces, function(as) {
    lapply(as, function(a) arc_key(a$xy, a$closed))
  })

  # How many rings claim each arc by its vertices, and how many actually
  # carry it as an arc. Those disagree where two structures meet along a
  # border they do not draw with the same points -- a vertex one of them
  # carries only as a point part-way along an edge. Such an arc cannot be
  # thinned once for both sides, so it is not thinned at all: left as drawn
  # it still meets its neighbour exactly. It costs a little size and is the
  # only thing that keeps the contract absolute.
  # An arc nobody shares can still be a hair away from a neighbour it merely
  # abuts, and thinning it by its own budget walks it across. So an arc with
  # another ring's geometry within NEAR units of it is thinned to TOL_MIN
  # rather than to its shape's budget.
  cell_of <- function(xy) paste(round(xy[, 1] / NEAR), round(xy[, 2] / NEAR))
  occupied <- new.env(parent = emptyenv())
  for (r in seq_along(rings)) {
    for (cl in unique(cell_of(rings[[r]]))) {
      occupied[[cl]] <- c(occupied[[cl]], r)
    }
  }
  crowded <- function(r, xy) {
    gx <- round(xy[, 1] / NEAR)
    gy <- round(xy[, 2] / NEAR)
    for (dx in -1:1) {
      for (dy in -1:1) {
        for (cl in unique(paste(gx + dx, gy + dy))) {
          if (any(occupied[[cl]] != r)) {
            return(TRUE)
          }
        }
      }
    }
    FALSE
  }

  claimed <- lapply(seq_along(pieces), function(r) {
    vapply(
      pieces[[r]],
      function(a) length(unique(owners[[vkey(a$xy)[1]]])),
      numeric(1)
    )
  })
  carried <- table(unlist(lapply(seq_along(pieces), function(r) {
    unique(vapply(keys[[r]], function(k) k$key, character(1)))
  })))

  tol_of <- list()
  arc_xy <- list()
  arc_closed <- list()
  unmatched <- 0L
  crowded_n <- 0L
  for (r in seq_along(pieces)) {
    for (j in seq_along(pieces[[r]])) {
      k <- keys[[r]][[j]]$key
      tol <- if (claimed[[r]][j] > 1 && carried[[k]] < claimed[[r]][j]) {
        unmatched <- unmatched + 1L
        0
      } else if (claimed[[r]][j] == 1 && crowded(r, pieces[[r]][[j]]$xy)) {
        crowded_n <- crowded_n + 1L
        TOL_MIN
      } else {
        ring_tol[r]
      }
      tol_of[[k]] <- min(c(tol_of[[k]], tol))
      xy <- pieces[[r]][[j]]$xy
      # Stored the way the key reads it, so that the flip recorded against
      # the key is what turns it back into this ring's direction.
      if (keys[[r]][[j]]$flip) {
        xy <- xy[rev(seq_len(nrow(xy))), , drop = FALSE]
      }
      arc_xy[[k]] <- xy
      arc_closed[[k]] <- pieces[[r]][[j]]$closed
    }
  }

  thin <- function(k, tol) {
    xy <- arc_xy[[k]]
    if (tol <= 0) {
      return(xy)
    }
    out <- dp(xy, tol)
    if (arc_closed[[k]]) {
      t <- tol
      while (nrow(out) < min(MIN_RING, nrow(xy)) && t > 1e-4) {
        t <- t / 2
        out <- dp(xy, t)
      }
    }
    out
  }
  simplified <- lapply(names(arc_xy), function(k) thin(k, tol_of[[k]]))
  names(simplified) <- names(arc_xy)

  rebuild <- function(r) {
    as <- keys[[r]]
    parts <- lapply(seq_along(as), function(j) {
      xy <- simplified[[as[[j]]$key]]
      if (as[[j]]$flip) {
        xy <- xy[rev(seq_len(nrow(xy))), , drop = FALSE]
      }
      xy
    })
    do.call(rbind, parts)
  }
  kept <- lapply(seq_along(rings), rebuild)

  for (i in seq_along(paths)) {
    mine <- which(owner_path == i)
    if (!length(mine)) {
      next
    }
    xml_set_attr(
      paths[[i]],
      "d",
      paste(vapply(kept[mine], emit, character(1)), collapse = "")
    )
  }

  attr_unmatched <<- attr_unmatched + unmatched
  attr_crowded <<- attr_crowded + crowded_n
  data.frame(
    id = xml_attr(paths, "id")[owner_path],
    mm2 = vapply(rings, shoelace, numeric(1)) / 100,
    tol_mm = ring_tol / 10,
    verts_before = vapply(rings, nrow, numeric(1)),
    verts_after = vapply(kept, nrow, numeric(1)),
    area_pct = 100 *
      (vapply(kept, shoelace, numeric(1)) /
        vapply(rings, shoelace, numeric(1)) -
        1)
  )
}

attr_unmatched <- 0L
attr_crowded <- 0L
dir.create(OUT, recursive = TRUE, showWarnings = FALSE)
files <- list.files(SRC, pattern = "[.]svg$", full.names = TRUE)
before <- sum(file.size(files))
log <- list()

for (f in files) {
  svg <- read_xml(f)
  ns <- xml_ns_rename(xml_ns(svg), d1 = "svg")
  one <- simplify_drawing(svg, ns)
  if (!is.null(one)) {
    one$drawing <- sub("[.]svg$", "", basename(f))
    log[[length(log) + 1]] <- one
  }
  write_xml(svg, file.path(OUT, basename(f)))
}

log <- do.call(rbind, log)
after <- sum(file.size(list.files(OUT, pattern = "[.]svg$", full.names = TRUE)))

cat(sprintf(
  "%d templates, %d rings\n  bytes    %.2f MB -> %.2f MB (%.0f%%)\n  vertices %d -> %d (%.0f%%)\n",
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
cat(sprintf(
  "  %d arc(s) left as drawn (shared, not matchable), %d thinned cautiously (a neighbour within %g units)\n",
  attr_unmatched,
  attr_crowded,
  NEAR
))
