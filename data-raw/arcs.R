# Topology-preserving decomposition of a drawing's rings into shared arcs
#
# Neighbouring structures share their border vertex for vertex, so thinning
# each ring on its own thins the two sides of a shared edge differently and
# they stop meeting. The fix is the one TopoJSON uses: cut every ring at the
# points where the set of rings sharing a vertex changes, simplify each
# resulting arc once, and give every ring that uses it the same result.
#
# Douglas-Peucker keeps both endpoints of what it is given, so the junctions
# survive, and it is symmetric under reversal, so an arc traversed the other
# way round by its neighbour thins to the mirrored sequence of the same
# points. Those two properties are what make shared borders stay coincident.

# The rings are rounded to the shipped precision before they get here, so a
# key is an exact identity rather than a tolerance.
vkey <- function(xy) sprintf("%.1f,%.1f", xy[, 1], xy[, 2])

# Which rings touch each vertex. A vertex's "signature" is that set; a run of
# vertices sharing one signature is an arc.
owner_map <- function(rings) {
  keys <- lapply(rings, vkey)
  flat <- unlist(keys)
  owner <- rep(seq_along(rings), lengths(keys))
  split(owner, flat)
}

signatures <- function(keys, owners) {
  vapply(
    owners[keys],
    function(o) paste(sort(unique(o)), collapse = "|"),
    character(1),
    USE.NAMES = FALSE
  )
}

# Cut a closed ring into maximal runs of equal signature. An arc is exactly
# one run: it must not reach into the next one, because the vertex that
# starts the next run is private to this ring, and appending it would give
# the two sides of a shared border different arcs again. Runs are adjacent in
# the ring, so reassembly is a plain concatenation, and Douglas-Peucker keeps
# each run's own endpoints. A ring whose signature never changes stays one
# closed arc.
ring_arcs <- function(xy, owners) {
  sig <- signatures(vkey(xy), owners)
  n <- nrow(xy)
  if (n < 3 || length(unique(sig)) == 1L) {
    return(list(list(xy = xy, closed = TRUE)))
  }
  cuts <- which(sig != c(sig[n], sig[-n]))
  starts <- cuts
  lapply(seq_along(starts), function(i) {
    from <- starts[i]
    nxt <- if (i < length(starts)) starts[i + 1] else starts[1]
    to <- if (nxt == 1L) n else nxt - 1L
    idx <- if (from <= to) from:to else c(from:n, seq_len(to))
    list(xy = xy[idx, , drop = FALSE], closed = FALSE)
  })
}

# One key per distinct arc, the same whichever way round it is walked.
#
# A closed arc needs rotation taken out as well: a structure and the hole it
# sits in are the same loop, but each ring starts it at its own vertex, so
# comparing the sequences as written makes two keys out of one border. The
# rotation itself is not recorded -- where a closed ring starts does not
# change the polygon -- but the direction is, because reversing a ring
# reverses its winding.
arc_key <- function(xy, closed = FALSE) {
  k <- vkey(xy)
  if (!closed) {
    fwd <- paste(k, collapse = ";")
    bwd <- paste(rev(k), collapse = ";")
    return(
      if (fwd <= bwd) {
        list(key = fwd, flip = FALSE)
      } else {
        list(key = bwd, flip = TRUE)
      }
    )
  }
  rotations <- function(x) {
    n <- length(x)
    vapply(
      which(x == min(x)),
      function(s) {
        paste(if (s == 1L) x else c(x[s:n], x[seq_len(s - 1L)]), collapse = ";")
      },
      character(1)
    )
  }
  fwd <- min(rotations(k))
  bwd <- min(rotations(rev(k)))
  if (fwd <= bwd) {
    list(key = fwd, flip = FALSE)
  } else {
    list(key = bwd, flip = TRUE)
  }
}
