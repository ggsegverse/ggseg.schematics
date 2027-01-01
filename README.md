

<!-- README.md is generated from README.qmd. Please edit that file -->

# ggseg.schematics <img src="man/figures/logo.png" align="right" height="138" alt="ggseg.schematics hex logo" />

<!-- badges: start -->

[![R-CMD-check](https://github.com/ggsegverse/ggseg.schematics/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/ggsegverse/ggseg.schematics/actions/workflows/R-CMD-check.yaml)
[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

Schematic subcortical atlases for the ggsegverse, and the template
drawings they are made from.

![Every template drawing, each shown whole with a red box round the
structures it is for, and beside it that box
enlarged.](man/figures/templates.svg "The 31 schematic template drawings, at MNI152 size and position.")

The templates are schematic drawings of subcortical structures at MNI152
size and position: the basal ganglia, thalamus, hippocampus, amygdala,
brainstem, hypothalamus, ventricles and more, each in the view that
shows it best, with the surrounding brain in grey. Every part of a
drawing is named, and tables next to the drawings give each part’s
structure and role and map MNI millimetres to the drawing, so an atlas
can be fitted into them.

## Installation

We recommend installing the ggseg-atlases through the ggsegverse
[r-universe](https://ggsegverse.r-universe.dev/#builds):

``` r
options(repos = c(
  ggsegverse = "https://ggsegverse.r-universe.dev",
  CRAN = "https://cloud.r-project.org"
))

install.packages("ggseg.schematics")
```

## Usage

The template drawings, one outline per structure and hemisphere:

``` r
library(ggseg.schematics)
schematic_drawings()[, c("drawing", "plane", "structure_type", "viewed_from")]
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
```

`schematic_template()` gives the path to one, to edit in a vector editor
or build an atlas from with ggseg.extra: `relabel_schematic_svg()` names
the structures with an atlas’s labels, `combine_schematic_svg()` stacks
drawings of one view, `mirror_schematic_svg()` flips a drawing to the
other hemisphere, and `create_schematic_from_svg()` reads the result as
an atlas. `check_schematic_templates()` checks a template set, and
compares it with a segmentation.

## Citation

The grey context, the white matter outlines and the corpus callosum
outline are traced from the ICBM 2009a template:

> Fonov V, Evans AC, Botteron K, Almli CR, McKinstry RC, Collins DL
> (2011). “Unbiased average age-appropriate atlases for pediatric
> studies.” *NeuroImage*, 54(1), 313-327. DOI:
> [10.1016/j.neuroimage.2010.07.033](https://doi.org/10.1016/j.neuroimage.2010.07.033)

The putamen, thalamus, accumbens, amygdala and hippocampus outlines
follow the Melbourne Subcortex Atlas; a publication using them must
cite:

> Tian Y, Margulies DS, Breakspear M, Zalesky A (2020). “Topographic
> organization of the human subcortex unveiled with functional
> connectivity gradients.” *Nature Neuroscience*, 23, 1421-1432. DOI:
> [10.1038/s41593-020-00711-6](https://doi.org/10.1038/s41593-020-00711-6)

The white matter lobes follow the nearest-cortex principle of
FreeSurfer’s wmparc and take their borders from a Desikan-Killiany atlas
in MNI space:

> Salat DH, Greve DN, Pacheco JL, et al. (2009). “Regional white matter
> volume differences in nondemented aging and Alzheimer’s disease.”
> *NeuroImage*, 44(4), 1247-1258. DOI:
> [10.1016/j.neuroimage.2008.10.030](https://doi.org/10.1016/j.neuroimage.2008.10.030)

> Desikan RS, Ségonne F, Fischl B, et al. (2006). “An automated labeling
> system for subdividing the human cerebral cortex on MRI scans into
> gyral based regions of interest.” *NeuroImage*, 31(3), 968-980. DOI:
> [10.1016/j.neuroimage.2006.01.021](https://doi.org/10.1016/j.neuroimage.2006.01.021)

and the ggseg package:

> Mowinckel AM, Vidal-Pineiro D (2020). “Visualization of Brain
> Statistics With R Packages ggseg and ggseg3d.” *Advances in Methods
> and Practices in Psychological Science*, 3(4), 466-483. DOI:
> [10.1177/2515245920928009](https://doi.org/10.1177/2515245920928009)

## Licence

MIT. The ICBM 2009a copyright notice and the Melbourne Subcortex Atlas
terms are kept in `inst/COPYRIGHTS`.

## Code of Conduct

Please note that the ggseg.schematics project is released with a
[Contributor Code of
Conduct](https://contributor-covenant.org/version/2/1/CODE_OF_CONDUCT.html).
By contributing to this project, you agree to abide by its terms.
