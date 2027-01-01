SCHEMATIC TEMPLATE SVGs (1 January 2027)
Two sets share these conventions: subcortical structures, and white matter slices (white-matter_*). Sections below describe the subcortical set unless they say otherwise; WHITE MATTER describes the other.
In ggseg.schematics only with-context/filled/ ships.
The viewed_from value "above" is written "superior" here.
These templates are whole-structure outlines: one path per structure and hemisphere. The subdivided drawings they were merged from (subfields, nuclei, head/body/tail, the five FreeSurfer callosum segments) are in the package source under data-raw/detailed, with their own regions.csv; subdivided atlases are fitted into the outlines here. The two *_detailed drawings were dropped as duplicates.
Schematic drawings at MNI size and position. This version replaces all earlier ones: every shape, coordinate and scale has changed.

COORDINATES
One scale for every file: 10 SVG units = 1 mm, origin at MNI 0,0,0, no offsets. svg_x = h_scale * (MNI mm), svg_y = v_scale * (MNI mm), see slices.csv. SVG y points down, so v_scale is -10. Views from the left (lateral, sagittal) have h_scale -10 (anterior left); basal-ganglia_medial has +10 (anterior right). Use viewBox, not width/height.

SPACE
slices.csv column "space": MNI152NLin2009aSym (ICBM 2009a nonlinear symmetric). Other MNI152 versions differ by a millimetre or two.
fsaverage / fsaverage5 (used by ggseg and FreeSurfer) is in MNI305, about 2 mm away. Convert an fsaverage-space atlas BEFORE overlaying or partitioning. From the FreeSurfer wiki (CoordinateSystems):
  MNI305 = M * [x y z 1] in MNI152          MNI152 = N * [x y z 1] in MNI305
   1.0022  0.0071 -0.0177  0.0528            0.9975 -0.0073  0.0176 -0.0429
  -0.0146  0.9990  0.0027 -1.5519            0.0146  1.0009 -0.0024  1.5496
   0.0129  0.0094  1.0027 -1.2012           -0.0130 -0.0093  0.9971  1.1840
ggseg.extra::check_schematic_templates(space = "MNI305") does this for you. Values matched to regions by name need no conversion.

FILES
with-context/ has the grey brain; structure-only/ does not. Same coordinates. filled/ is coloured, outline/ is line art with the same paths.
slices.csv    one row per drawing. structure_type = "slice" or "projection" describes the COLOURED STRUCTURES; structure_at_mm is the plane of a slice, or what was projected. context_type and context_at_mm describe the GREY BACKDROP, which is always a slice. basal-ganglia is therefore a projection of x>0 drawn over the slice x=-4.
regions.csv   one row per path: id, structure, hemisphere (left, right, midline, any, both), role, behind, colour, aseg_id.
              aseg_id: FreeSurfer label number of the structure, several joined by ";" when the outline spans several (the five callosum segments). Empty = not in aseg.
              role: region = coloured part; neighbour = grey structure next to it; backdrop = grey brain.
              behind: structures drawn in front of this one in a projection, so only its visible part is in the file.

NAMING
- id = structure_hemisphere, e.g. putamen_right, thalamus_left, brainstem_midline. Unique within a file.
- hemisphere is left, right or midline. Drawings that show one side show the right hemisphere.
- data-structure and data-hemisphere on each path, and "structure" and "hemisphere" in regions.csv, say which structure and side a shape belongs to. ggseg.extra::relabel_schematic_svg() uses them to rename shapes with an atlas's labels.
- Grey paths are inside <g id="context"> and their ids start with context_.
- The <svg> root has data-drawing, data-plane, data-viewed-from, data-structure-type, data-units-per-mm. There is no <text>.

GEOMETRY
Regions do not overlap. A path may hold several closed rings: in basal-ganglia_medial the visible putamen is two pieces because the pallidum and caudate cross in front of it.
Note: a stroke is drawn on both sides of each border. Use fill only, or a thin line, when computing anything.

CHECKING
In R: ggseg.extra::check_schematic_templates(dir) checks geometry only; add segmentation = "SEG.nii.gz", labels = "labels_X.csv" for size and position in mm, and space = "MNI305" for an fsaverage-space segmentation.
labels_*.csv map Melbourne S4, Harvard-Oxford and an MNI aseg onto the structure names used here.

WHAT EACH OUTLINE IS BASED ON
Melbourne S4 outline: putamen, thalamus, accumbens, amygdala, hippocampus (dorsal). So agreement with Melbourne is by construction; judge these by the other two checks.
Redrawn to agree with Harvard-Oxford and aseg: caudate, pallidum (Melbourne crops both).
Cerebellum (cerebellum_coronal) and its white matter: traced from ICBM 2009a tissue maps (white matter above 35%, smoothed, main piece only).
Drawn by eye on ICBM 2009a, guided by aseg: ventral DC, choroid plexus, vessel, optic chiasm, nerve and tract, inferior lateral ventricle, and in the aseg_* drawings also the ventricles, callosum, sagittal thalamus, posterior caudate and pallidum. Ventral DC is a FreeSurfer grouping, not an anatomical structure; its borders follow the aseg convention. Vessel is a 4 mm spot under the putamen.
Traced from the ICBM 2009a white-matter map (x = 0 +/- 1 mm, 50% threshold): corpus callosum (callosum_sagittal). The detailed version divides it as FreeSurfer mri_cc does, in five equal lengths along the principal axis, with aseg labels.
Placed by eye on the ICBM 2009a T1: brainstem, ventricles, midbrain outline, hypothalamus outline, anterior commissure, septum.
Typical position and size, NOT checked against any segmentation: claustrum, habenula, pineal, STN, substantia nigra, red nucleus, zona incerta and fields of Forel, basal forebrain nuclei, brainstem nuclei, geniculates, caudate tail beyond the trigone.
Outlines of small nuclei (brainstem, subthalamus, basal forebrain, epithalamus) are schematic. Have an anatomist review them.
Left and right are mirror images. Melbourne and Harvard-Oxford are in MNI152NLin6Asym; the backdrop is ICBM 2009a symmetric. The spaces differ by a millimetre or two.

WHITE MATTER
White matter as regions in a slice, not as tracts: axial z=-12, 10, 30; coronal y=-20, 1, 14; sagittal x=9, 26, 37. The outline, including every gyral blade, is the real white matter boundary of the ICBM 2009a template (50% white matter probability). Shapes are lobes, with the corpus callosum, internal capsule, cingulum and brainstem tracts kept separate. Each point takes the nearest cortical region in 3D (the principle of FreeSurfer's wmparc), from an MNI Desikan-Killiany atlas, then smoothed. Grey context is all grey matter in the slice; ventricles and sulci are empty. The source set, with deep sections guided by JHU ICBM-DTI-81 and gyral (wmparc-like) schemes, is in the package source under data-raw/white-matter.
Licence: the lobar borders derive from a Desikan-Killiany atlas distributed with the atlasreader package. Confirm FreeSurfer's and that atlas's terms before redistributing.

LICENCES
Coloured drawings: free to use. Outlines based on Melbourne: the atlas may be used, modified and distributed; any publication using it must cite Tian Y et al. (2020) Nat Neurosci, doi:10.1038/s41593-020-00711-6.
Harvard-Oxford and aseg were used only for measuring; nothing from them is included.
Grey backdrop: ICBM 2009a nonlinear symmetric. Copyright (C) 1993-2009 Louis Collins, McConnell Brain Imaging Centre, Montreal Neurological Institute, McGill University; use, copying, modification and distribution permitted provided this notice is kept. Confirm against the template's own licence file before release. Cite Fonov V et al. (2011) NeuroImage 54:313-327.

ABBREVIATIONS (in the detailed drawings)
hippocampus: EC entorhinal, PaS para-, PrS presubiculum, Sub subiculum, CA1-4, DG dentate gyrus, ML molecular layer, HF hippocampal fissure, HATA hippocampus-amygdala transition area
thalamus: AV, MD(m/l), MV midline, CM, LD, LP, VA, VL, VP(M/L), PuA/PuM/PuL/PuI pulvinar, LGN, MGN, R reticular
amygdala: La lateral, B basal, AB accessory basal, Co cortical, Me medial, Ce central
basal ganglia: GPe/GPi external/internal pallidum, STN subthalamic nucleus, SNc/SNr substantia nigra, NAc accumbens, ALIC anterior limb of internal capsule
basal forebrain: MS/LS septum, VDB/HDB diagonal band, NBM nucleus basalis, BNST, VP VENTRAL PALLIDUM (in thalamus files VP is ventral posterior), AC anterior commissure, IC/ExtC internal/external capsule, LV lateral ventricle
subthalamus: ZI zona incerta, H1/H2 fields of Forel, RN red nucleus
epithalamus: MHb/LHb habenula, HbC habenular commissure, SM stria medullaris
brainstem: SCP superior cerebellar peduncle, VTA, PAG, DR/MnR dorsal/median raphe, LC locus coeruleus, PN pontine nuclei, ION inferior olive, SC superior colliculus, Crus crus cerebri
hypothalamus: POA preoptic, SCN, SON, PVN, AH anterior, DMH, VMH, Arc arcuate, PH posterior, MB mammillary body, Inf infundibulum, OC optic chiasm
ventricles: LV-*, V3, V4, Aqueduct (partly hidden behind the temporal horn)
