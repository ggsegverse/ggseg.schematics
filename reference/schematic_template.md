# Schematic template drawings

The package's SVG templates: schematic drawings of subcortical
structures and white matter slices at MNI152 size and position, 10 SVG
units to the millimetre with the origin at MNI 0, 0, 0. Each structure
is one path per hemisphere, with an `id` such as `putamen_right` and
`data-structure` and `data-hemisphere` attributes; grey context sits in
a `<g id="context">` group. Fit your own atlas into a drawing, or edit
one and read it back with `ggseg.extra::create_schematic_from_svg()`.

## Usage

``` r
schematic_template(drawing)

schematic_drawings()
```

## Arguments

- drawing:

  Name of a drawing, as listed by `schematic_drawings()`.

## Value

`schematic_drawings()`: a data frame with one row per drawing.
`schematic_template()`: the path to the drawing's SVG file.

## Details

`schematic_drawings()` lists the drawings with their plane, whether the
structures are a slice or a projection, the side they are seen from, and
the scale and offset that map MNI millimetres to SVG units. The
structure, hemisphere and role of every path are in `regions.csv` next
to the drawings; `README.txt` there describes both tables.

## Examples

``` r
drawings <- schematic_drawings()
drawings[, c("drawing", "plane", "structure_type", "viewed_from")]
#>                      drawing    plane structure_type viewed_from
#> 1      basal-ganglia_lateral sagittal     projection     lateral
#> 2       basal-ganglia_medial sagittal     projection      medial
#> 3          accumbens_coronal  coronal          slice   posterior
#> 4           amygdala_coronal  coronal          slice   posterior
#> 5        hippocampus_coronal  coronal          slice   posterior
#> 6         hippocampus_dorsal    axial     projection    superior
#> 7            thalamus_dorsal    axial     projection    superior
#> 8         epithalamus_dorsal    axial     projection    superior
#> 9    basal-forebrain_coronal  coronal          slice   posterior
#> 10       subthalamus_coronal  coronal          slice   posterior
#> 11            midbrain_axial    axial          slice    superior
#> 12        brainstem_sagittal sagittal     projection     lateral
#> 13 brainstem_sagittal_nuclei sagittal     projection     lateral
#> 14     hypothalamus_sagittal sagittal          slice     lateral
#> 15        ventricles_lateral sagittal     projection     lateral
#> 16         claustrum_lateral sagittal     projection     lateral
#> 17     aseg_coronal-anterior  coronal          slice   posterior
#> 18    aseg_coronal-posterior  coronal          slice   posterior
#> 19             aseg_sagittal sagittal          slice     lateral
#> 20        cerebellum_coronal  coronal          slice   posterior
#> 21        optic-chiasm_axial    axial     projection    superior
#> 22         callosum_sagittal sagittal          slice     lateral
#> 23   white-matter_axial_z-12    axial          slice    superior
#> 24    white-matter_axial_z10    axial          slice    superior
#> 25    white-matter_axial_z30    axial          slice    superior
#> 26 white-matter_coronal_y-20  coronal          slice   posterior
#> 27   white-matter_coronal_y1  coronal          slice   posterior
#> 28  white-matter_coronal_y14  coronal          slice   posterior
#> 29  white-matter_sagittal_x9 sagittal          slice     lateral
#> 30 white-matter_sagittal_x26 sagittal          slice     lateral
#> 31 white-matter_sagittal_x37 sagittal          slice     lateral
schematic_template("thalamus_dorsal")
#> [1] "/home/runner/work/_temp/Library/ggseg.schematics/templates/with-context/filled/thalamus_dorsal.svg"
```
