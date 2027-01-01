WHITE MATTER SECTIONS
White matter as regions in a slice, not as tracts. The outline, including every gyral blade, is the real white matter boundary of the MNI template (50% white matter probability). Same conventions as the subcortical and callosum sets.

SLICES   axial z=-12, 10, 30; coronal y=-20, 1, 14; sagittal x=9, 26, 37. Together they show all 34 Desikan-Killiany gyri.
SCHEMES  each slice comes four ways, tiling the same outline:
_sections  deep sections, and the remaining white matter by lobe
_deep      the same deep sections only; the remaining white matter is pale context
_lobar     lobes, with the corpus callosum, internal capsule and brainstem tracts kept separate
_gyral     FreeSurfer Desikan-Killiany names, as in wmparc, e.g. superiorfrontal_l

HOW THE BORDERS WERE MADE
Deep sections: drawn for this set, sized and placed using the JHU ICBM-DTI-81 atlas as a guide, then clipped to the white matter outline. They are deliberately FULLER than JHU, which leaves gaps at section edges; here they reach the grey matter or the next section. Schematic, not JHU data.
Lobes and gyri: each point takes the nearest cortical region in 3D (the principle FreeSurfer uses for wmparc), from an MNI Desikan-Killiany atlas, then smoothed. Small islands were merged into a neighbour.
Differences from real wmparc: FreeSurfer leaves deep white matter unlabelled beyond a set distance from cortex; here it is filled to the nearest gyrus. Values matched by name are fine; shapes are illustrative.
A gyrus appears only in slices that cut it. No single slice shows all of them.
In _lobar and _gyral, "Brainstem" groups the peduncle, corticospinal and pontine tracts that are white matter at the 50% threshold; other brainstem tissue stays grey.

CHECKED AGAINST JHU
check_jhu.csv. Deep sections contain a median of 84% of the matching JHU section (68 comparisons). Lower Dice is expected because the sections are fuller. Weakest: uncinate-fasciculus at coronal_y1 (30%); cerebral-peduncle at sagittal_x9 (32%); external-capsule at coronal_y1 (35%); tapetum at axial_z10 (40%); cerebral-peduncle at axial_z-12 (47%); external-capsule at sagittal_x26 (49%); external-capsule at axial_z-12 (51%). Usually the template has less than 50% white matter there. The superior fronto-occipital fasciculus is not drawn: too thin in these slices.
Lobar and gyral borders have not been compared with FreeSurfer output.

FILES
with-context/ and structure-only/, each filled/ and outline/. slices.csv, regions.csv, check_drawings.py as in the other sets.
Path id = region name, with _l / _r in axial and coronal drawings (left of image = left hemisphere). Callosum and fornix cross the midline and have no suffix. data-structure gives the full section name, or for gyri the lobe, so a union by structure gives lobes.
One path can contain several separate pieces, because a slice cuts through gyral blades.
Regions do not overlap; neighbours share identical border vertices. Left and right are mirror images. Grey context = all grey matter in the slice; ventricles and sulci are empty.
10 SVG units = 1 mm, origin MNI 0,0,0. Use viewBox, not width/height.

SPACE
slices.csv column "space": MNI152NLin2009aSym (ICBM 2009a nonlinear symmetric). Other MNI152 versions differ by a millimetre or two.
fsaverage / fsaverage5 (used by ggseg and FreeSurfer) is in MNI305, about 2 mm away. Convert an fsaverage-space atlas BEFORE overlaying or partitioning. From the FreeSurfer wiki (CoordinateSystems):
  MNI305 = M * [x y z 1] in MNI152          MNI152 = N * [x y z 1] in MNI305
   1.0022  0.0071 -0.0177  0.0528            0.9975 -0.0073  0.0176 -0.0429
  -0.0146  0.9990  0.0027 -1.5519            0.0146  1.0009 -0.0024  1.5496
   0.0129  0.0094  1.0027 -1.2012           -0.0130 -0.0093  0.9971  1.1840
check_drawings.py does this for you with --mni305. Values matched to regions by name need no conversion.

ABBREVIATIONS
CC corpus callosum; ACR/SCR/PCR anterior/superior/posterior corona radiata; ALIC/PLIC/RLIC anterior limb, posterior limb, retrolenticular part of internal capsule; EC external capsule (includes extreme capsule here); SLF superior longitudinal fasciculus; SS sagittal stratum; UF uncinate fasciculus; PCT pontine crossing tract; PTR posterior thalamic radiation (includes optic radiation); CP cerebral peduncle; CST corticospinal tract; MCP middle cerebellar peduncle (at x=26 this is all the cerebellar white matter in the slice)

LICENCES
Section shapes: free to use. Outline and grey matter: ICBM 2009a nonlinear symmetric. Copyright (C) 1993-2009 Louis Collins, McConnell Brain Imaging Centre, Montreal Neurological Institute, McGill University; use, copying, modification and distribution permitted provided this notice is kept. Confirm against the template's own licence file before release.
Lobar and gyral borders derive from a Desikan-Killiany atlas in MNI space distributed with the atlasreader package. Check FreeSurfer's licence terms before redistributing those two schemes. JHU was used only for guidance and measuring; none of its data is included.
CITE: Mori S et al. (2008) NeuroImage 40:570-582 (JHU sections). Salat DH et al. (2009) NeuroImage 44:1247-1258 (nearest-cortex white matter). Desikan RS et al. (2006) NeuroImage 31:968-980. Fonov V et al. (2011) NeuroImage 54:313-327.
