#' Schematic template drawings
#'
#' The package's SVG templates: schematic drawings of subcortical structures
#' and white matter slices at MNI152 size and position, 10 SVG units to the
#' millimetre with the origin at MNI 0, 0, 0.
#' Each structure is one path per hemisphere, with an `id` such as
#' `putamen_right` and `data-structure` and `data-hemisphere` attributes;
#' grey context sits in a `<g id="context">` group.
#' Fit your own atlas into a drawing, or edit one and read it back with
#' `ggseg.extra::create_schematic_from_svg()`.
#'
#' `schematic_drawings()` lists the drawings with their plane, whether the
#' structures are a slice or a projection, the side they are seen from, and
#' the scale and offset that map MNI millimetres to SVG units.
#' The structure, hemisphere and role of every path are in
#' `regions.csv` next to the drawings; `README.txt` there describes both
#' tables.
#'
#' @param drawing Name of a drawing, as listed by `schematic_drawings()`.
#'
#' @return `schematic_drawings()`: a data frame with one row per drawing.
#'   `schematic_template()`: the path to the drawing's SVG file.
#' @export
#' @examples
#' drawings <- schematic_drawings()
#' drawings[, c("drawing", "plane", "structure_type", "viewed_from")]
#' schematic_template("thalamus_dorsal")
schematic_template <- function(drawing) {
  drawings <- schematic_drawings()$drawing
  if (
    !is.character(drawing) || length(drawing) != 1L || !drawing %in% drawings
  ) {
    stop(
      "`drawing` must be one of: ",
      paste(drawings, collapse = ", "),
      call. = FALSE
    )
  }
  template_file("with-context", "filled", paste0(drawing, ".svg"))
}

#' @rdname schematic_template
#' @export
schematic_drawings <- function() {
  utils::read.csv(template_file("slices.csv"))
}

template_file <- function(...) {
  system.file("templates", ..., package = "ggseg.schematics", mustWork = TRUE)
}
