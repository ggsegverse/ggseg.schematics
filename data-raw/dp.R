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
