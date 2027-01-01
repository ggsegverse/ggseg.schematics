# Builds the shipped templates from the drawings in data-raw: every
# structure's parts are merged into one outline per hemisphere.
# - data-raw/detailed: subcortical structures, subdivided into subfields,
#   nuclei and segments. The two *_detailed drawings duplicate others.
# - data-raw/white-matter: white matter slices in four schemes; the lobar
#   scheme is the template, the deep (JHU-like) and gyral (wmparc-like)
#   schemes belong with the atlas packages that use them.
# Subdivisions are one parcellation scheme each; the templates keep only the
# outlines that subregions are fitted into. Drawings that show one side were
# drawn and checked against the right hemisphere, so their paired structures
# become "right"; unpaired ones become "midline".
#
# This writes the templates at the drawings' full vertex count. Always run
# data-raw/simplify_templates.R afterwards: it thins them in place, to about
# an eighth of the bytes, and skipping it silently ships the unthinned set.
library(xml2)

templates <- here::here("inst", "templates")
drawn <- file.path(templates, "with-context", "filled")

read_set <- function(set, keep, rename = identity) {
  dir <- here::here("data-raw", set)
  slices <- read.csv(file.path(dir, "slices.csv"))
  slices <- slices[keep(slices$drawing), ]
  regions <- read.csv(file.path(dir, "regions.csv"))
  regions <- regions[regions$drawing %in% slices$drawing, ]
  regions$aseg_id <- as.character(regions$aseg_id %||% NA)
  source <- file.path(dir, paste0(slices$drawing, ".svg"))
  names(source) <- rename(slices$drawing)
  regions$drawing <- rename(regions$drawing)
  slices$drawing <- rename(slices$drawing)
  list(slices = slices, regions = regions, source = source)
}
sets <- list(
  read_set("detailed", function(d) !grepl("_detailed$", d)),
  read_set(
    "white-matter",
    function(d) grepl("_lobar$", d),
    function(d) sub("_lobar$", "", d)
  )
)
slices <- do.call(rbind, lapply(sets, `[[`, "slices"))
slices$viewed_from[slices$viewed_from == "above"] <- "superior"
regions <- do.call(rbind, lapply(sets, `[[`, "regions"))
source <- unlist(lapply(sets, `[[`, "source"))

regions$behind[is.na(regions$behind)] <- ""
unpaired <- c(
  "brainstem",
  "aqueduct",
  "third-ventricle",
  "fourth-ventricle",
  "dorsal-raphe",
  "median-raphe",
  "periaqueductal-gray",
  "corpus-callosum",
  "optic-chiasm"
)
one_sided <- regions$role == "region" & regions$hemisphere == "any"
regions$hemisphere[one_sided] <- ifelse(
  regions$structure[one_sided] %in% unpaired,
  "midline",
  "right"
)
# Two aseg ids are left;right; a one-sided drawing shows the right.
right_side <- one_sided & regions$hemisphere == "right"
regions$aseg_id[right_side] <- sub("^.*;", "", regions$aseg_id[right_side])

ring_path <- function(ring) {
  xy <- sprintf("%.2f %.2f", ring[, 1], -ring[, 2])
  paste0("M", xy[1], paste0(" L", xy[-1], collapse = ""), " Z")
}

outline_path <- function(geometry) {
  rings <- unlist(
    lapply(sf::st_cast(geometry, "POLYGON"), unclass),
    recursive = FALSE
  )
  paste(vapply(rings, ring_path, character(1)), collapse = " ")
}

coarsen_drawing <- function(drawing) {
  svg <- source[[drawing]]
  rows <- regions[regions$drawing == drawing, ]
  parts <- rows[rows$role == "region", ]

  shapes <- ggseg.formats::atlas_sf(ggseg.extra::create_schematic_from_svg(
    svg,
    labels = parts$id,
    min_coverage = 0
  ))
  parts$whole <- paste(parts$structure, parts$hemisphere, sep = "_")
  wholes <- unique(parts$whole)

  doc <- read_xml(svg)
  part_nodes <- xml_find_all(
    doc,
    "//*[local-name() = 'path' and @data-structure and
      not(ancestor::*[local-name() = 'g' and @id = 'context'])]"
  )
  anchor <- part_nodes[[1]]
  for (whole in wholes) {
    members <- parts[parts$whole == whole, ]
    outline <- sf::st_union(sf::st_geometry(
      shapes[shapes$label %in% members$id, ]
    ))
    xml_add_sibling(
      anchor,
      "path",
      id = whole,
      `data-structure` = members$structure[1],
      `data-hemisphere` = members$hemisphere[1],
      fill = members$colour[1],
      `fill-rule` = "evenodd",
      d = outline_path(outline),
      .where = "before"
    )
  }
  xml_remove(part_nodes)
  context_nodes <- xml_find_all(
    doc,
    "//*[local-name() = 'g' and @id = 'context']//*[local-name() = 'path']"
  )
  context_ids <- xml_attr(context_nodes, "id")
  xml_set_attr(
    context_nodes,
    "data-hemisphere",
    rows$hemisphere[match(context_ids, rows$id)]
  )
  root <- xml_root(doc)
  xml_set_attr(root, "data-drawing", drawing)
  xml_set_attr(
    root,
    "data-viewed-from",
    slices$viewed_from[slices$drawing == drawing]
  )
  write_xml(doc, file.path(drawn, paste0(drawing, ".svg")))

  merged <- do.call(
    rbind,
    lapply(wholes, function(whole) {
      members <- parts[parts$whole == whole, ]
      behind <- unique(unlist(strsplit(members$behind, ";", fixed = TRUE)))
      data.frame(
        drawing = drawing,
        id = whole,
        structure = members$structure[1],
        hemisphere = members$hemisphere[1],
        role = "region",
        behind = paste(behind, collapse = ";"),
        colour = members$colour[1],
        aseg_id = paste(
          unique(stats::na.omit(members$aseg_id)),
          collapse = ";"
        )
      )
    })
  )
  rbind(rows[rows$role != "region", ], merged)
}

unlink(list.files(drawn, full.names = TRUE))
coarse <- do.call(rbind, lapply(slices$drawing, coarsen_drawing))
write.csv(
  coarse,
  file.path(templates, "regions.csv"),
  row.names = FALSE,
  quote = FALSE,
  na = ""
)
write.csv(
  slices,
  file.path(templates, "slices.csv"),
  row.names = FALSE,
  quote = FALSE
)
