# matlab-imaging-utils

Shared MATLAB helper functions for the microscopy image-analysis projects
[`live-cell-tracing`](../live-cell-tracing) and
[`if-image-analysis`](../if-image-analysis). Add `functions/` and
`third_party/` (with subfolders) to your MATLAB path.

## Contents

### `functions/`
| Function | Purpose |
|----------|---------|
| `splitC3` / `splitC3_old` | Split an occasional "channel-3" (protein, e.g. MCP/53BP1) out of a mostly 2-colour `.dax` movie and blank the borrowed slices |
| `cropAroundLocus` | Crop a sub-volume/movie around a tracked locus |
| `dist3DfromLocus` | 3D distance of spots from a reference locus |
| `assignSpotToCell` | Assign detected spots to segmented cell/nucleus labels |
| `createLabelMaskFromRegions` | Build a label mask from region definitions |
| `findDensities` | Detect density/spot regions above a threshold |
| `loadIFDataset` | Read & compile IF RegionProps CSVs into a struct, grouped by condition |
| `createGroupedData` | Reshape cell arrays into grouped vectors for violin/box plots |
| `FindProcessiveFrames` | Flag processive segments within a distance trace |
| `CompContactWaitingKMFixedDist` | Kaplan–Meier contact waiting-time analysis at a fixed distance |
| `CompFirstPassage_reverse` | First-passage-time computation (reverse) |
| `offsets_nm_toStageZ_nm` | Convert reported nm offsets to stage-Z in nm |

### `third_party/saveastiff_4.5/`
`saveastiff` / `loadtiff` by YoonOh Tak — fast multi-page TIFF I/O. Distributed
under its own BSD license; see
[`third_party/saveastiff_4.5/license.txt`](third_party/saveastiff_4.5/license.txt).

## Dependencies

- MATLAB R2023b+ with the Image Processing and Statistics toolboxes.
- Several functions use `varargin` parsing via `ParseVariableArguments`, which is
  **not** included here — add your lab's common MATLAB-functions toolbox to the
  path.

## License

Original code (everything outside `third_party/`) is MIT — see
[LICENSE](LICENSE). Bundled third-party code retains its own license.
