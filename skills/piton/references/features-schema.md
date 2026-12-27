# Piton OpenCASCADE Feature & Action Schema Reference

Every call to `piton_propose_features` (or `piton preview`) takes a typed `action` JSON object. All numeric dimensions are canonical **millimeters** (`units: "mm"`).

## Top-Level `ModelingAction` Forms

1. **Single new feature**:
   ```json
   { "type": "feature", "profiles": [ /* 0..8 profiles */ ], "command": { /* CreateFeatureCommand */ } }
   ```
2. **Multi-step sequence (1–24 ordered steps)**:
   ```json
   {
     "type": "steps",
     "steps": [
       { "type": "feature", "profiles": [...], "command": {...} },
       { "type": "feature", "profiles": [...], "command": {...} }
     ]
   }
   ```
3. **Edit an existing feature**:
   ```json
   { "type": "editFeature", "command": { "type": "editExtrude", "units": "mm", "featureId": "extrude1", ... } }
   ```
4. **Edit an existing sketch profile**:
   ```json
   { "type": "editProfile", "profile": { /* full updated ProfileFeature with same id */ } }
   ```
5. **Delete a leaf feature (no remaining dependents)**:
   ```json
   { "type": "deleteFeature", "featureId": "edgeFillet1" }
   ```

---

## Profile Kinds (`profiles[]`)

Common fields on every profile:
- `id`: string matching `^[A-Za-z][A-Za-z0-9_-]{0,63}$`
- `name`: human-readable label
- `plane`: `"XY" | "XZ" | "YZ" | "custom"`
- `offset?`: number (mm offset along principal plane normal; omit when using `support`)
- `support?`: `ExtrusionSupport | BrepFaceSupport`
- `sketchIntent?`: `{ "constraints": [ ... ] }`

### 1. `rectangle` (**lower-left corner-anchored!**)
```json
{
  "id": "baseRect",
  "name": "Base plate",
  "kind": "rectangle",
  "plane": "XY",
  "origin": [-40, -25],
  "width": 80,
  "height": 50
}
```
- **Coordinate convention**: `rectangle` spans `[origin.u, origin.u + width] × [origin.v, origin.v + height]` (default `origin = [0, 0]` spans `[0..width, 0..height]`).
- To center a `W × H` rectangle around `[0, 0]`, set `"origin": [-W/2, -H/2]` and **omit** `{"kind": "origin"}` from `sketchIntent`. Only add a `"kind": "origin"` constraint when `origin` is omitted (`[0, 0]`).

### 2. `circle` (**center-anchored!**)
```json
{
  "id": "ringSketch",
  "name": "Flange ring",
  "kind": "circle",
  "plane": "XY",
  "diameter": 60,
  "innerDiameter": 20
}
```
- `circle` is **centered** at `origin` (`[cx, cy]`, default `[0, 0]`). `innerDiameter` is optional (for concentric annuli/spacers/tubes). Omit `origin` when centered at `[0, 0]`.

### 3. `polygon`
```json
{
  "id": "polySketch",
  "name": "Bracket outline",
  "kind": "polygon",
  "plane": "XZ",
  "vertices": [[0, 0], [60, 0], [60, 12], [12, 12], [12, 50], [0, 50]]
}
```
- 3–32 counter-clockwise non-self-intersecting `[u, v]` vertices.
- Supports `paramExprs` on `offset` and 2D vertex coordinates `vertices.<idx>.0` / `vertices.<idx>.1` (e.g. `{"vertices.2.0": "L * cos(60)", "vertices.2.1": "L * sin(60)"}`; `sin`/`cos`/`tan` take **degrees**, `sinRad`/`cosRad`/`tanRad` take radians, and constants include `pi`/`PI`, `tau`/`TAU`, `E`).

### 4. `analyticSketch` (lines, 3-point arcs, circles, multi-contour, open sketches for ribs/open cuts)
```json
{
  "id": "profileSketch",
  "name": "Contoured profile",
  "kind": "analyticSketch",
  "plane": "XY",
  "entities": [
    { "id": "e1", "kind": "line", "start": [0, 0], "end": [40, 0] },
    { "id": "e2", "kind": "threePointArc", "start": [40, 0], "via": [50, 10], "end": [40, 20] },
    { "id": "e3", "kind": "line", "start": [40, 20], "end": [0, 20] },
    { "id": "e4", "kind": "line", "start": [0, 20], "end": [0, 0] },
    { "id": "e5", "kind": "circle", "center": [15, 10], "diameter": 8 }
  ],
  "contours": [
    { "id": "outer", "entityIds": ["e1", "e2", "e3", "e4"] },
    { "id": "hole", "entityIds": ["e5"] }
  ],
  "constructionAxes": [],
  "trims": [],
  "dimensions": []
}
```
- For **open contours** (used by `rib` or open-contour `extrude` cuts), set `"open": true` on the contour.
- Entities can carry `"construction": true` for reference geometry.

---

## Support & B-rep Reference Objects

Always copy exact `faceId` / `edgeId` / coordinates from `piton_inspect_part` — never fabricate IDs.

- **`BrepFaceSupport`** (for hosting sketches or `holeWizard` on a planar B-rep face):
  ```json
  {
    "kind": "brepFace",
    "faceId": "<from inspect.brepFaces>",
    "origin": [x, y, z],
    "normal": [nx, ny, nz],
    "localU": [ux, uy, uz],
    "localV": [vx, vy, vz]
  }
  ```
- **`ExtrusionSupport`** (shorthand for faces of a rectangular extrude):
  - Cap face: `{ "kind": "extrusionCap", "featureId": "extrude1", "side": "start" | "end" }`
  - Side face: `{ "kind": "extrusionSide", "featureId": "extrude1", "side": "uMin" | "uMax" | "vMin" | "vMax" }`
- **`BrepFaceRef`** (for `shell.removedFaces` and `shell.faceOverrides[].face`):
  ```json
  { "faceId": "<id>", "surfaceKind": "plane", "witnessPoint": [x, y, z], "normal": [nx, ny, nz] }
  ```
- **`BrepMirrorFaceRef`** (for `bodyMirror.faceRef` / `featureMirror.faceRef`):
  ```json
  { "kind": "brepFace", "faceId": "<id>", "origin": [x, y, z], "normal": [nx, ny, nz] }
  ```
- **`BrepEdgeRef`** (for `edgeFillet.edges` and `edgeChamfer.edges`):
  ```json
  { "edgeId": "<id>", "curveKind": "line", "midpoint": [x, y, z], "tangent": [tx, ty, tz] }
  ```

---

## Feature Commands (`command`)

Every command requires `"units": "mm"`. Auto-assigned IDs follow `<kind><N>` (`extrude1`, `extrude2`, `revolve1`, `edgeFillet1`, `edgeChamfer1`, `holeWizard1`, `shell1`, `rib1`, `mirror1`, `material1`).

### `extrude` (boss / cut, 1- or 2-direction, through-all, up-to-next)
```json
{
  "type": "extrude",
  "units": "mm",
  "profileId": "baseRect",
  "distance": 12,
  "direction": "forward",
  "endCondition": "blind"
}
```
- Optional fields:
  - `targetBodyId`: required on all secondary boss/cut features (must be the immediately preceding body feature ID)
  - `operation`: `"add" | "cut"` (required whenever `targetBodyId` is set)
  - `direction`: `"forward" | "reverse" | "symmetric"`
  - `endCondition`: `"blind" | "throughAll" | "upToNext"` (`throughAll` / `upToNext` require `operation: "cut"` and a positive `distance`)
  - `distance2`: positive number for two-direction blind extrudes (`direction: "forward"`)
  - `contourIds`: `string[]` to extrude specific contours from an `analyticSketch`
  - `openSide`: `"left" | "right"` for open-contour cuts

### `physicalRevolve` (360° solid boss or cut around a cardinal axis or sketch construction axis)
```json
{
  "type": "physicalRevolve",
  "units": "mm",
  "profileId": "halfSection",
  "axis": { "origin": [0, 0, 0], "direction": [0, 0, 1] },
  "angleDegrees": 360
}
```
- **Constraints**:
  - `angleDegrees` must be `360` (full 360° revolution; partial-angle revolves are not yet supported).
  - `axis.direction` must be a principal cardinal axis (`[1,0,0]`, `[0,1,0]`, `[0,0,1]` or negatives) lying in the sketch plane (or provide `constructionAxisId` referencing an `analyticSketch` construction axis).
  - Optional: `targetBodyId`, `operation` (`"add" | "cut"`), `constructionAxisId`, `contourIds`.

### `bentBar` (3D circular solid bar / hollow pipe sweep along a 3D polyline with bend fillets)
```json
{
  "type": "bentBar",
  "units": "mm",
  "points": [[0, 0, 0], [0, 0, 200], [180, 0, 200]],
  "diameter": 15.875,
  "innerDiameter": 12.0,
  "bendRadius": 28
}
```
- `points`: 2–256 ordered 3D `[x, y, z]` centerline coordinates in mm (consecutively distinct).
- `diameter`: outer circular cross-section diameter in mm (`> 0`).
- `innerDiameter?`: optional bore diameter (`0 < innerDiameter < diameter`) for hollow tubes, pipes, and conduit.
- `bendRadius?`: optional tangent fillet radius at interior corners (each segment length must exceed the adjacent corner trim lengths so fillets do not overlap).
- Optional: `targetBodyId`, `operation` (`"add" | "cut"`).
- **Use cases**: rebar, stirrups, J/L anchor bolts, helical springs, bent plumbing/gas/conduit pipe runs, wireframes, and railings.

### `edgeFillet` / `edgeChamfer` (real OCCT B-rep fillets & chamfers on linear or curved edges)
```json
{
  "type": "edgeFillet",
  "units": "mm",
  "targetBodyId": "extrude2",
  "edges": [
    { "edgeId": "...", "curveKind": "line", "midpoint": [0, 0, 10], "tangent": [1, 0, 0] }
  ],
  "radius": 2
}
```
- For `edgeChamfer`, replace `"type": "edgeChamfer"` and `"radius"` with `"distance"`.

### `holeWizard` (simple, counterbore, or countersink holes on any planar face)
```json
{
  "type": "holeWizard",
  "units": "mm",
  "targetBodyId": "extrude1",
  "plane": "custom",
  "support": {
    "kind": "brepFace",
    "faceId": "...",
    "origin": [0, 0, 10],
    "normal": [0, 0, 1],
    "localU": [1, 0, 0],
    "localV": [0, 1, 0]
  },
  "holeType": "counterbore",
  "diameter": 6.6,
  "cboreDiameter": 11,
  "cboreDepth": 6,
  "endCondition": "throughAll",
  "points": [[-20, 0], [20, 0]]
}
```
- `holeType`: `"simple" | "counterbore" | "countersink"`
- `endCondition`: `"blind"` (requires `depth`) | `"throughAll"` | `"upToNext"`
- Countersink fields: `csinkDiameter`, `csinkAngle` (degrees, e.g. `90` or `82`).

### `shell` (hollow solid with optional multi-thickness per-face overrides)
```json
{
  "type": "shell",
  "units": "mm",
  "targetBodyId": "extrude1",
  "defaultThickness": 3,
  "removedFaces": [
    { "faceId": "...", "surfaceKind": "plane", "witnessPoint": [0, 0, 40], "normal": [0, 0, 1] }
  ],
  "faceOverrides": [
    {
      "face": { "faceId": "...", "surfaceKind": "plane", "witnessPoint": [0, 0, 0], "normal": [0, 0, -1] },
      "thickness": 6
    }
  ]
}
```
- Pass `"removedFaces": []` for a closed hollow shell; optional `"outward": true` to offset outward.

### `rib` (structural stiffener from an open `analyticSketch` contour)
```json
{
  "type": "rib",
  "units": "mm",
  "targetBodyId": "extrude2",
  "profileId": "ribLine",
  "contourId": "c1",
  "thickness": 5,
  "side": "both"
}
```
- `side`: `"both" | "first" | "second"`; optional `"flipMaterialDirection": true`.

### `bodyMirror` / `featureMirror`
```json
{
  "type": "bodyMirror",
  "units": "mm",
  "targetBodyId": "revolve1",
  "plane": "XY"
}
```
- Mirror across either `plane` (`"XY" | "XZ" | "YZ"`, optional `planeOffset`) OR `faceRef` (`BrepMirrorFaceRef`; do not combine `faceRef` and `planeOffset`).
- `featureMirror` also sets `sourceFeatureId` (or `sourceFeatureIds`) and `"geometryPattern": false`.

### `orientBody` (rotate a body or place a selected planar B-rep face flat on `Z = 0`)
```json
{
  "type": "orientBody",
  "units": "mm",
  "targetBodyId": "extrude9",
  "alignFace": {
    "faceId": "<from inspect.selectedBrepEntity.face.id or inspect.brepFaces>",
    "surfaceKind": "plane",
    "witnessPoint": [x, y, z],
    "normal": [nx, ny, nz]
  },
  "targetNormal": [0, 0, -1],
  "groundToZ0": true
}
```
- Optional fields (at least one of `alignFace`, `rotateDegrees`, `translate`, or `groundToZ0: true` is required):
  - `alignFace`: planar `BrepFaceRef` whose outward normal is rotated onto `targetNormal` (default `[0, 0, -1]`, flat on the `Z = 0` bottom build plane).
  - `targetNormal`: unit `[nx, ny, nz]` target outward direction (default `[0, 0, -1]`).
  - `rotateDegrees`: `[rx, ry, rz]` Euler rotation in degrees around the solid's center.
  - `translate`: `[tx, ty, tz]` translation in mm.
  - `groundToZ0`: boolean (defaults to `true` when `alignFace` is set without a custom `targetNormal`; shifts `Z_min` cleanly to `0`).

### `material` (exact physical mass calculation)
```json
{
  "type": "material",
  "units": "mm",
  "materialName": "Plain Carbon Steel",
  "densityGPerCm3": 7.8
}
```
- Standard densities (`g/cm³`): `ABS` (`1.02`), `PLA` (`1.24`), `Acetal (POM)` (`1.41`), `6061-T6 Aluminum` (`2.7`), `Plain Carbon Steel` (`7.8`), `AISI 304 Stainless Steel` (`8.0`).

### Single-Body Rectangular Plate Shortcuts
Use **only** when there is a single base rectangular extrude (`extrude1`) and no secondary ordered `add`/`cut` steps:
- `hole`: `{ "type": "hole", "units": "mm", "bodyId": "extrude1", "x": 10, "y": 10, "diameter": 6, "xRef": "minX", "yRef": "minY" }`
- `linearPattern`: `{ "type": "linearPattern", "units": "mm", "bodyId": "extrude1", "sourceHoleId": "hole1", "count": 4, "spacingX": 20, "spacingY": 0 }`
- `fillet` / `chamfer`: `{ "type": "fillet", "units": "mm", "bodyId": "extrude1", "edgeSet": "verticalOuterPerimeter", "radius": 5 }`

### Edit Commands (`type: "editFeature"`)
Prefix any command with `edit` and pass `featureId` instead of `targetBodyId`/`bodyId`/`profileId`:
`editExtrude`, `editPhysicalRevolve`, `editEdgeFillet`, `editEdgeChamfer`, `editHoleWizard`, `editShell`, `editRib`, `editBodyMirror`, `editFeatureMirror`, `editFullRound`, `editOrientBody`, `editBentBar`, `editMaterial`, `editHole`, `editLinearPattern`, `editFillet`, `editChamfer`.

### Assembly Pattern & Mirror Caps (`piton_propose_assembly` / `piton_patch_assembly`)
- `linearPattern`: `count1` in `1..32`, `count2` in `1..32`, total instances `count1 * count2 <= 64`.
- `circularPattern`: `count` in `2..64`.
- `linearPattern`, `circularPattern`, and `mirrorComponents` support both leaf occurrences and nested sub-assembly `insert` IDs in `seedOccurrenceIds`, but **cannot chain the derived output ID of another pattern**—use a 2D `linearPattern` (`direction1` + `direction2`) or pattern a sub-assembly instead.
