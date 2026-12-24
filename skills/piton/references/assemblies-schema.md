# Piton Parametric Assemblies Schema (`browser-assembly-typescript/v1`)

Every Assembly document stores an ordered array of typed `AssemblyOperation` records (`units: "mm"`). Pass the complete ordered array to `piton_propose_assembly` (CLI: `piton propose-assembly --file ops.json`), inspect the solved poses/DOFs/residuals, and commit via `piton_commit_preview`.

---

## 1. Component & Sub-Assembly Insert (`kind: "insert"`)

Insert either a committed **Part** document or a committed **Assembly** document (nested Sub-Assembly) from the same project.

```json
{
  "kind": "insert",
  "id": "jaw-sub",
  "name": "Movable Jaw Sub-Assembly",
  "partId": "<committed-part-or-assembly-uuid>",
  "partRevisionId": "<optional-pinned-content-revision-id>",
  "fixed": false,
  "flexible": false,
  "transform": {
    "translationMm": [0, 40, 0],
    "rotationDeg": [0, 0, 0]
  },
  "color": "#38bdf8",
  "hidden": false,
  "transparent": false,
  "suppressed": false
}
```

### Key Rules
- **Fixed `(f)`**: If omitted, the **first** `insert` defaults to `fixed: true` (`0 DOF`) and all subsequent inserts default to `fixed: false` (floating).
- **Rigid vs. Flexible Nested Sub-Assemblies**:
  - `flexible: false` (default): the sub-assembly solves internally once and enters the parent SE(3) solver as **one single 6-DOF composite rigid body**. All child Parts move together as a rigid unit.
  - `flexible: true`: the sub-assembly's child bodies and internal mates are promoted into the parent SE(3) solver so internal degrees of freedom (e.g., an articulated hinge or linkage inside a sub-assembly) solve jointly with parent mates!
- **Cycle Protection**: Recursive self-references (`A → A`) and mutual cycles (`A → B → A`) are rejected deterministically (`invalid_reference`).
- **Nested Occurrence Paths**: Reference any face inside a nested sub-assembly using `"<subInsertId>::<childOccId>"` (or multi-level `"a::b::c"`), matching the `id` returned by `piton_inspect_assembly`.

---

## 2. Entity References (`AssemblyEntityRef`)

```json
{ "occurrenceId": "base", "faceId": "face-3" }
{ "occurrenceId": "jaw-sub::jaw-plate", "faceId": "face-1" }
{ "occurrenceId": "crank", "plane": "XY" }
```

- Either `faceId` (exact live B-rep face ID from `piton_inspect_assembly`) OR `plane` (`"XY"` | `"XZ"` | `"YZ"` local plane of the occurrence).
- Never invent `faceId` values — stage `insert` operations first and read the deduplicated local face catalog from `assembly.partFacesByPartId[occ.partId]` (referenced via `occ.facesRefPartId`; pinned revision overrides may include inline `occ.faces`).

---

## 3. Assembly Mates (`kind: "mate"`)

All 14 Standard, Kinematic/Limit, and Mechanical mate types solve jointly in 3D SE(3) via damped Levenberg–Marquardt with exact Jacobian nullspace DOF analysis and MateXpert minimal conflict-set diagnostics.

```json
{
  "kind": "mate",
  "id": "mate-screw-1",
  "name": "Lead Screw Helical Drive",
  "mateKind": "screw",
  "a": { "occurrenceId": "lead-screw", "faceId": "face-cyl-shaft" },
  "b": { "occurrenceId": "jaw-sub::jaw", "faceId": "face-cyl-bore" },
  "pitchMmPerRev": 4,
  "reverse": false,
  "alignment": "aligned",
  "suppressed": false
}
```

### Standard Mates

| `mateKind` | Required Entities | Optional Params | Geometric Constraint |
|---|---|---|---|
| `coincident` | `a` (plane), `b` (plane) | `alignment`: `"anti-aligned"` (default, face-to-face) \| `"aligned"` (flush) | Coplanar & normal alignment |
| `concentric` | `a` (cylinder), `b` (cylinder) | `alignment`: `"aligned"` \| `"anti-aligned"` (default closest) | Coaxial cylinder centerlines |
| `width` | `a`, `a2` (parallel tab planes on A), `b`, `b2` (parallel wall planes on B) | `alignment` | Centers mid-plane of `(a, a2)` exactly between `(b, b2)` |
| `parallel` | `a` (plane/cyl), `b` (plane/cyl) | `alignment` | Parallel normals / axes |
| `perpendicular` | `a` (plane/cyl), `b` (plane/cyl) | — | Orthogonal normals / axes (`90°`) |
| `distance` | `a` (plane), `b` (plane) | `distanceMm` (`>= 0`), `alignment` | Exact signed offset between parallel planes |
| `angle` | `a` (plane/cyl), `b` (plane/cyl) | `angleDeg` (`0..180°`), `alignment` | Exact angle between normals / axes |

### Kinematic & Limit Mates

| `mateKind` | Required Entities | Params | Geometric Constraint |
|---|---|---|---|
| `limitDistance` | `a` (plane), `b` (plane) | `minMm`, `maxMm` (`minMm <= maxMm`), `alignment` | Parallel planes with hard travel stops `[minMm, maxMm]` |
| `limitAngle` | `a` (plane/cyl), `b` (plane/cyl) | `minDeg`, `maxDeg` (`0 <= minDeg <= maxDeg <= 180`), `alignment` | Bounded angular swing `[minDeg, maxDeg]` |
| `tangent` | `a`, `b` (cyl↔plane or cyl↔cyl) | `alignment`: `"anti-aligned"` (external) \| `"aligned"` (internal) | Exact tangency (`d = R` or `d = R_A ± R_B`) |
| `slot` | `a` (pin cyl), `b` (slot end/side), optional `b2` | Optional `minMm`, `maxMm` (coaxial guide) | Pin constrained along slot centerline with end stops |

### Mechanical Mates

| `mateKind` | Required Entities | Params | Geometric & Kinematic Constraint |
|---|---|---|---|
| `screw` | `a` (screw cyl), `b` (nut/housing cyl) | `pitchMmPerRev` (`> 0`), `reverse` (`false` = RH, `true` = LH), `alignment` | Coaxiality + unwrapped helical coupling `Δs = ±(pitch / 2π) · Δθ` across unlimited revolutions |
| `gear` | `a` (gear A cyl), `b` (gear B cyl) | `ratio` (`ω_B / ω_A > 0`), `reverse` (`false` = opposing external spur gears, `true` = same-direction internal/belt) | Unwrapped angular ratio coupling `Δθ_B = (±ratio) · Δθ_A` across unlimited revolutions |
| `hinge` | `a` (cyl), `b` (cyl); optional `a2` (plane), `b2` (plane) | Optional `minDeg`, `maxDeg`, `alignment` | Shorthand combining `concentric(a, b)` + optional axial `coincident(a2, b2)` + optional angular limits |

---

## 4. Component Patterns & Mirroring

Pattern operations expand seed occurrences (including Rigid Sub-Assemblies) and automatically roll up quantities in the Assembly BOM and multi-body STEP export.

### Circular Pattern (`kind: "circularPattern"`)
```json
{
  "kind": "circularPattern",
  "id": "pat-bolts",
  "name": "6x M8 Bolt Ring",
  "seedOccurrenceIds": ["bolt-1", "nut-1"],
  "axisRef": { "occurrenceId": "flange-a", "faceId": "face-bore" },
  "count": 6,
  "angleDeg": 360,
  "equalSpacing": true,
  "skipIndices": []
}
```
- `axisRef` may reference a cylindrical face OR pass explicit `axisOrigin: [x,y,z]` + `axisDirection: [dx,dy,dz]`.
- `skipIndices` uses 1-based instance indices (`2..count`) to omit individual patterned instances.

### Linear Pattern (`kind: "linearPattern"`)
```json
{
  "kind": "linearPattern",
  "id": "pat-pins",
  "name": "Pin Grid",
  "seedOccurrenceIds": ["pin-1"],
  "direction1": [1, 0, 0],
  "spacing1Mm": 25,
  "count1": 4,
  "direction2": [0, 1, 0],
  "spacing2Mm": 20,
  "count2": 2
}
```

### Mirror Components (`kind: "mirrorComponents"`)
```json
{
  "kind": "mirrorComponents",
  "id": "mirror-brackets",
  "name": "Mirror Left Bracket",
  "seedOccurrenceIds": ["bracket-l"],
  "plane": "YZ"
}
```
- Mirror plane can be `"XY"` | `"XZ"` | `"YZ"` (with optional `planeOffsetMm`) OR a planar face via `planeRef: { occurrenceId, faceId }`.

---

## 5. Exploded View Steps (`kind: "explodeStep"`)

```json
{
  "kind": "explodeStep",
  "id": "exp-1",
  "name": "Pull Movable Jaw Sub-Assembly",
  "occurrenceIds": ["jaw-sub"],
  "direction": [0, 1, 0],
  "distanceMm": 45
}
```
- Listing a sub-assembly ID (`"jaw-sub"`) automatically explodes all child occurrences belonging to that sub-assembly together.
- `occurrenceIds` may also reference any `roofThatch.id` so a GPU palm-thatch over-roof lifts cleanly with dashed trails in vertical exploded diagrams.
- Drive live interpolation via `piton_set_exploded_view` (`factor: 0..1`).

---

## 5b. Non-B-Rep Organic Palm-Thatch Roof Cover (`kind: "roofThatch"`)

Persist organic tropical palm-thatch / palapa / nipa / reed roof covers cleanly in `browser-typescript/v1` assembly source without bloating OpenCASCADE B-rep geometry, interference checks, BOM, Cut Lists, or STEP/STL/.3mf exports:

```json
{
  "kind": "roofThatch",
  "id": "palm-over-roof",
  "name": "01 Palm Over-Roof",
  "style": "palm-thatch",
  "geometry": {
    "kind": "gable",
    "centerMm": [0, 0],
    "ridgeLengthMm": 12400,
    "spanMm": 9200,
    "eaveElevationZMm": 3950,
    "pitchDeg": 24,
    "ridgeAxis": "X",
    "ridgeGapMm": 220
  },
  "thicknessMm": 110,
  "courseSpacingMm": 280,
  "eaveFringeMm": 220,
  "rakeFringeMm": 120,
  "frondScatter": {
    "enabled": true,
    "density": "lush",
    "weathered": 0.35,
    "seed": 42
  },
  "paramExprs": {
    "ridgeLengthMm": "roof_L",
    "pitchDeg": "roof_pitch"
  }
}
```

- `style`: `"palm-thatch"` (default) | `"penca-palapa"` | `"nipa-palm"` | `"reed-thatch"`.
- `geometry`:
  - `kind: "gable"` shorthand (`centerMm: [x, y]`, `ridgeLengthMm`, `spanMm`, `eaveElevationZMm`, `pitchDeg`, optional `ridgeAxis: "X" | "Y"`, optional `ridgeGapMm` to leave crisp clearance for a ventilated metal ridge cap).
  - OR `kind: "planes"` explicit slopes (`planes: [{ originMm: [x, y, z], widthMm, slopeRunMm, pitchDeg, yawDeg }]`, where `originMm` is the center of the eave edge on the soffit underside).
- `paramExprs`: bind Global Parameters using either gable shorthands (`ridgeLengthMm`, `spanMm`, `eaveElevationZMm`, `pitchDeg`, `ridgeGapMm`) or explicit paths (`geometry.ridgeLengthMm`, `geometry.planes.0.pitchDeg`, `thicknessMm`, `courseSpacingMm`, `eaveFringeMm`, `rakeFringeMm`).
- **Rendering & Integration**: clean stepped massing envelope in `"engineering"`/`"shaded"`, fibrous triplanar PBR bed + dark veranda soffit + single-draw-call GPU instanced drooping palm fronds & shaggy eave/rake fringes with soft shadows & section clipping in `"realistic"`; lifts cleanly in `explodeStep`; toggles, ghosts (X-Ray), and solos via `piton_manage_layers` (`includeRoofThatch`, `roofThatchIds`, or natural-language queries `"palm"`, `"thatch"`, `"over-roof"`); reports non-fabricated sloped area (`m²` / `sq ft`) and estimated dead load (`kg` / `lb` at ~22 kg/m²) in `piton_assembly_report` (`roofCoverTakeoff`).

---

## 6. Controlled Motion Studies, 3D Surface Contact, Interference, Clearance & Section View

- **Controlled Motion Studies & 3D Surface Contact (`kind: "motionStudy"` + `piton_manage_motion`)**:
  Persist multi-phase SolidWorks-style installation/mechanism studies directly in `browser-typescript/v1` assembly source (non-B-rep; strictly excluded from BOM, Cut List, STEP, and fabrication release):
  ```json
  {
    "kind": "motionStudy",
    "id": "top_down_install",
    "name": "Top-Down Ceiling Installation",
    "durationSec": 5.5,
    "fps": 30,
    "phases": [
      { "id": "drop", "label": "Drop-In", "startSec": 0, "endSec": 2.0 },
      { "id": "deploy", "label": "Deploy Trim", "startSec": 2.0, "endSec": 4.0 },
      { "id": "clamp", "label": "Clamp Flush", "startSec": 4.0, "endSec": 5.5 }
    ],
    "initialOffsets": [
      { "occurrenceId": "sub_c1::housing", "groupOccurrenceIds": ["sub_c1::cam_drive", "sub_c1::blade_0"], "translationMm": [0, 0, 75] },
      { "occurrenceId": "sub_c1::blade_0", "axis": [0, 0, 1], "angleDeg": 52, "pivot": [-308, 0, 24.4] }
    ],
    "motors": [
      { "id": "m_drop", "name": "Lower Fixture", "occurrenceId": "sub_c1::housing", "groupOccurrenceIds": ["sub_c1::cam_drive", "sub_c1::blade_0"], "kind": "linear", "axis": [0, 0, -1], "startSec": 0, "endSec": 2.0, "displacementMm": 75, "profile": "harmonic", "stopOnContact": true },
      { "id": "m_cam", "name": "Turn Cam Ring", "occurrenceId": "sub_c1::cam_drive", "kind": "rotary", "axis": [0, 0, 1], "pivot": [-354, 0, 33.6], "startSec": 2.0, "endSec": 4.0, "angleDeg": -52, "profile": "harmonic" },
      { "id": "m_clamp", "name": "Clamp Collar Flush", "occurrenceId": "sub_c1::top_clamp", "kind": "linear", "axis": [0, 0, -1], "startSec": 4.0, "endSec": 5.5, "displacementMm": 30, "profile": "harmonic", "stopOnContact": true }
    ],
    "contactGroups": [
      { "id": "cg_hole", "name": "Drywall Hole Contact", "groupA": ["sub_c1::ceiling_buck"], "groupB": ["sub_c1::housing", "sub_c1::blade_0"], "response": "stop", "contactToleranceMm": 0.15, "reportSnags": true },
      { "id": "cg_clamp", "name": "Clamp Flush Seat", "groupA": ["sub_c1::ceiling_buck"], "groupB": ["sub_c1::top_clamp"], "response": "stop", "contactToleranceMm": 0.15, "reportSnags": false }
    ],
    "couplings": [
      { "id": "cp_iris", "name": "Cam to Blades", "driverOccurrenceId": "sub_c1::cam_drive", "driverKind": "rotary", "driverAxis": [0, 0, 1], "followerKind": "rotary", "ratio": 1, "followerTargets": [{ "occurrenceId": "sub_c1::blade_0", "axis": [0, 0, 1], "pivot": [-308, 0, 24.4] }] }
    ]
  }
  ```
  - `contactGroups[].response`: `"stop"` (exact adaptive-bisection flush arrest & snag detection), `"deflect"` (rotational contact torque deflecting hinged followers along their axis, e.g. drywall bore folding umbrella petals inward), or `"push"` (linear friction-cone push along a slider axis).
  - Run & verify via `piton_manage_motion({ action: "run" })`, scrub to inspect keyframes (`piton_manage_motion({ action: "scrub", progress: 0.5, showContacts: true })` + `piton_capture_viewport`), and start live 60 FPS playback via `piton_manage_motion({ action: "play" })`.
- **Single-DOF Drive Motion (`piton_drive_motion`)**:
  - `{"mode": "rotate", "occurrenceId": "lead-screw", "value": 360}` — integrates in safe sub-steps (scaled by gear ratios, stopping cleanly at `limitDistance`/`limitAngle` hard stops) without mutating committed revisions.
  - `{"mode": "translate", "occurrenceId": "slider", "value": 25}`
  - `{"mode": "reset"}` — restores solved base poses.
- **Interference Detection (`piton_check_interference`)**: exact pairwise OCCT `BRepAlgoAPI_Common` overlap check with glowing red 3D clash overlay.
- **Minimum Clearance (`piton_measure_clearance`)**: exact OCCT `BRepExtrema_DistShapeShape` between any two leaf occurrences (`occurrenceAId`, `occurrenceBId`) returning `distanceMm`, `pointA`, `pointB`, plus a lime-green 3D witness segment.
- **Assembly Section View (`piton_set_section_view`)**: `{"enabled": true, "plane": "XZ", "offset": 0, "flip": false}` renders distinct per-occurrence solid stencil caps across all components simultaneously.

---

## 7. Project Global Parameters, Equations & Validation Reports (Single Source of Truth)

Define project-wide parameters via `piton_set_parameters` (CLI: `piton params set --file params.json`):
```json
[
  { "name": "frame_X", "expression": "6058", "units": "mm", "description": "20-ft ISO external length" },
  { "name": "frame_Y", "expression": "2438", "units": "mm", "description": "External width" },
  { "name": "frame_Z", "expression": "2591", "units": "mm", "description": "External height" },
  { "name": "tube_W", "expression": "100", "units": "mm" },
  { "name": "tube_H", "expression": "100", "units": "mm" },
  { "name": "wall_t", "expression": "3", "units": "mm" },
  { "name": "insert_depth", "expression": "100", "units": "mm" },
  { "name": "clearance", "expression": "0.5", "units": "mm" },
  { "name": "conn_wall", "expression": "10", "units": "mm" },
  { "name": "conn_outer", "expression": "tube_W + 2 * (conn_wall + clearance)", "units": "mm" },
  { "name": "cut_X", "expression": "frame_X - 2 * (conn_wall + clearance)", "units": "mm" }
]
```
- Built-in equation functions & constants: `sin(deg)`, `cos(deg)`, `tan(deg)` take **DEGREES** (`sinRad(rad)`, `cosRad(rad)`, `tanRad(rad)` take radians); also `abs`, `sqrt`, `floor`, `ceil`, `round`, `min`, `max`; built-in constants `pi` / `PI`, `tau` / `TAU`, and `E`.
- Bind any numeric field on a Part feature or Assembly operation using `paramExprs`, including flat fields (`"width": "tube_W"`, `"distance": "cut_X"`), tuples (`"origin.0": "-tube_W / 2"`, `"transform.translationMm.0": "span_X"`), and 2D `polygon` vertex coordinates (`"vertices.<idx>.0"`, `"vertices.<idx>.1"`, e.g. `"vertices.2.0": "arm_len * cos(60)"`, `"vertices.2.1": "arm_len * sin(60)"`).
- Updating any Global Parameter via `piton_set_parameters` atomically re-evaluates all bound Parts (via OCCT), re-solves dependent Assemblies using unambiguous topological face-provenance rebinding, and commits new `needs_human_review` revisions!
- Generate a full Dimensional, Interference, Connectivity, BOM & Automatic Tube Cut List Validation Report via `piton_assembly_report` (`{"runInterference": true}`).
- Generate a dimensioned ISO A3 Landscape Third-Angle 2D Engineering Drawing SVG (Front, Top, Right, Isometric views via exact OCCT `HLRBRep_Algo`, automatic overall & bore dimensions, BOM/Cut List table, and review-only title block) via `piton_export_drawing` (CLI: `piton drawing --out assembly-drawing.svg`).

