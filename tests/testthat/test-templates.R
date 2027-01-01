describe("schematic_drawings()", {
  it("lists every drawing with its MNI mapping", {
    drawings <- schematic_drawings()
    expect_true(all(
      c("drawing", "plane", "viewed_from", "h_scale", "v_scale") %in%
        names(drawings)
    ))
    expect_true(all(file.exists(vapply(
      drawings$drawing,
      schematic_template,
      character(1)
    ))))
  })

  it("names every shape by structure and side", {
    regions <- utils::read.csv(system.file(
      "templates",
      "regions.csv",
      package = "ggseg.schematics"
    ))
    shapes <- regions[regions$role == "region", ]
    expect_true(all(shapes$hemisphere %in% c("left", "right", "midline")))
    expect_identical(
      shapes$id,
      paste(shapes$structure, shapes$hemisphere, sep = "_")
    )
    expect_contains(
      schematic_drawings()$drawing,
      c("basal-ganglia_medial", "white-matter_axial_z10")
    )
  })

  it("uses anatomical terms for the side a drawing is seen from", {
    expect_true(all(
      schematic_drawings()$viewed_from %in%
        c("superior", "inferior", "anterior", "posterior", "lateral", "medial")
    ))
  })
})

describe("schematic_template()", {
  it("returns the path to an SVG", {
    expect_match(
      schematic_template("thalamus_dorsal"),
      "thalamus_dorsal\\.svg$"
    )
  })

  it("rejects an unknown drawing", {
    expect_error(schematic_template("striatum"), "must be one of")
    expect_error(schematic_template(c("a", "b")), "must be one of")
  })
})
