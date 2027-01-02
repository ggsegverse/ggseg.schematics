# Schematic templates

A schematic template is a drawing of brain structures at MNI152 size and
position, with every part of it named. It is not a rendering of a brain.
It is a diagram, drawn so that a structure stays recognisable at the
size a figure actually prints at, where a faithful outline would be a
smudge.

This package ships the drawings and the tables that describe them.
Building an atlas out of one is ggseg.extra’s job; see
[`vignette("schematic-atlases", package = "ggseg.extra")`](https://ggsegverse.github.io/ggseg.extra/articles/schematic-atlases.html)
for that. This vignette is about the templates themselves: what is in
them, how a drawing relates to millimetres, and what you need to know to
edit one or add your own.

## Finding a drawing

[`schematic_drawings()`](https://ggsegverse.github.io/ggseg.schematics/reference/schematic_template.md)
lists them with the properties that decide which one you want.

``` r

drawings <- schematic_drawings()
nrow(drawings)
#> [1] 31
head(drawings[, c("drawing", "plane", "structure_type", "viewed_from")])
#>                 drawing    plane structure_type viewed_from
#> 1 basal-ganglia_lateral sagittal     projection     lateral
#> 2  basal-ganglia_medial sagittal     projection      medial
#> 3     accumbens_coronal  coronal          slice   posterior
#> 4      amygdala_coronal  coronal          slice   posterior
#> 5   hippocampus_coronal  coronal          slice   posterior
#> 6    hippocampus_dorsal    axial     projection    superior
```

`plane` and `viewed_from` are the view. `structure_type` is the more
consequential one:

- a `slice` shows what a cut at one depth passes through, and a
  structure away from that plane is genuinely not in it
- a `projection` flattens everything along the viewing axis, so it shows
  the whole structure and says nothing about what lies on top of what

[`schematic_template()`](https://ggsegverse.github.io/ggseg.schematics/reference/schematic_template.md)
gives you the path to one.

``` r

basename(schematic_template("thalamus_dorsal"))
#> [1] "thalamus_dorsal.svg"
```

That is an SVG file. Nothing stops you opening it in a vector editor,
changing it, and using your copy instead.

## What is inside a drawing

Every shape carries its own identity, so the file is readable without
the tables:

``` r

library(xml2)
drawing <- read_xml(schematic_template("thalamus_dorsal"))
paths <- xml_find_all(drawing, "//*[local-name()='path']")
head(data.frame(
  id = xml_attr(paths, "id"),
  structure = xml_attr(paths, "data-structure"),
  hemisphere = xml_attr(paths, "data-hemisphere")
), 5)
#>               id       structure hemisphere
#> 1 context_cortex cerebral-cortex       both
#> 2  thalamus_left        thalamus       left
#> 3 thalamus_right        thalamus      right
```

Paths are plain polygons — only `M`, `L` and `Z`. There are no curves
and no transforms, so you can treat the coordinates as a list of points
and nothing will surprise you.

## The two tables

`regions.csv` says what each path is.

``` r

templates <- system.file("templates", package = "ggseg.schematics")
regions <- read.csv(file.path(templates, "regions.csv"))
thalamus <- regions[regions$drawing == "thalamus_dorsal", ]
head(thalamus[, c("id", "structure", "hemisphere", "role")])
#>                id       structure hemisphere     role
#> 46 context_cortex cerebral-cortex       both backdrop
#> 47  thalamus_left        thalamus       left   region
#> 48 thalamus_right        thalamus      right   region
```

`role` is what to do with a shape:

- `backdrop` is the grey context, the brain the structures sit in
- `region` is a structure an atlas can be fitted into
- `neighbour` is drawn for orientation but is not a target

`behind` names the structures drawn in front of a shape, which is how a
drawing records that one thing hides another.

`slices.csv` says where the drawing is and how big.

``` r

slices <- schematic_drawings()
slices[slices$drawing == "thalamus_dorsal", c(
  "space", "structure_at_mm", "svg_units_per_mm",
  "horizontal_axis", "h_scale", "h_offset",
  "vertical_axis", "v_scale", "v_offset"
)]
#>                space structure_at_mm svg_units_per_mm horizontal_axis h_scale
#> 7 MNI152NLin2009aSym  z (from above)               10           mni_x      10
#>   h_offset vertical_axis v_scale v_offset
#> 7        0         mni_y     -10        0
```

## From millimetres to the page

The six `*_axis`, `*_scale` and `*_offset` columns are the whole
mapping. Each page coordinate comes from one MNI axis:

    x_svg = h_scale * mni[horizontal_axis] + h_offset
    y_svg = v_scale * mni[vertical_axis] + v_offset

The scales carry the sign, which is where the flips live: SVG counts y
downwards, so a view whose vertical axis runs upwards in the brain has a
negative `v_scale`.

``` r

to_page <- function(drawing, mni) {
  s <- schematic_drawings()
  s <- s[s$drawing == drawing, ]
  axis <- c(mni_x = "x", mni_y = "y", mni_z = "z")
  c(
    x = s$h_scale * mni[[axis[[s$horizontal_axis]]]] + s$h_offset,
    y = s$v_scale * mni[[axis[[s$vertical_axis]]]] + s$v_offset
  )
}

# the middle of the right thalamus, roughly
to_page("thalamus_dorsal", list(x = 11, y = -19, z = 8))
#>   x   y 
#> 110 190
```

`svg_units_per_mm` is the same information as a single number, for when
you only need a size rather than a position. At 10 units per millimetre,
a shape 35 units across is 3.5 mm across.

## Editing one, or drawing your own

The templates are ordinary SVG, so the useful thing to know is what has
to stay true rather than what tool to use:

- every coloured path needs an `id`, a `data-structure` and a
  `data-hemisphere`, and a row in `regions.csv` that agrees with them
- coloured parts must not overlap, and the parts of one structure must
  meet without slivers between them
- the backdrop goes in a group with `id="context"`
- keep the paths as polygons; curves would need a different reader

`ggseg.extra::check_schematic_templates()` checks all of that for a
folder of templates, and will compare the drawings against a
segmentation volume if you give it one. It is worth running after any
edit, because the failures it catches are mostly invisible by eye: a
sliver a hundredth of a millimetre wide looks like a clean border at any
zoom you would normally use.

## Where the drawings come from

The grey context and the white matter outlines are traced from the ICBM
2009a template. The putamen, thalamus, accumbens, amygdala and
hippocampus follow the Melbourne Subcortex Atlas. `inst/COPYRIGHTS` has
the terms, and the README has the citations a publication using them
needs.
