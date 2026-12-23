# Piton Parametric Assembly Recipes (6-Assembly Benchmark Suite)

Battle-tested patterns for building multi-part mechanical assemblies in Piton with zero interferences, exact DOF counts, kinematic motion, BOM roll-up, and multi-body STEP export.

---

## Recipe 1: Door Hinge (Concentric + Coincident + Width + Rotational DOF)

- **Parts**:
  1. `Hinge Leaf A`: plate (`60 × 40 × 4 mm`) + 2 outer knuckle cylinders (`Ø12 OD / Ø6 bore`) along X.
  2. `Hinge Leaf B`: plate (`60 × 40 × 4 mm`) + 1 center knuckle cylinder (`Ø12 OD / Ø6 bore`) fitting cleanly between Leaf A's outer knuckles.
  3. `Hinge Pin`: `Ø6 × 64 mm` cylinder with cap flange.
- **Mates**:
  - `leaf-a`: Fixed `(f)`.
  - `concentric(leaf-b knuckle bore, leaf-a knuckle bore)` + `width(leaf-b knuckle end faces, leaf-a inner knuckle walls)` → leaves **1 rotational DOF** (`0°..180°` swing).
  - `concentric(pin shaft, leaf-a bore)` + `coincident(pin head underside, leaf-a outer knuckle end)` → pin retains only spin DOF.
- **Verify**: `piton_drive_motion` (`mode: "rotate", occurrenceId: "leaf-b", value: 90`), `piton_check_interference` (`0` clashes), `piton_export_step` (`3` solids).

---

## Recipe 2: Swivel Caster Wheel (Width + Concentric + Coincident + Interference Check + CoM)

- **Parts**: `Mounting Plate`, `Fork Bracket`, `Wheel`, `Axle Bolt`, `Axle Nut` (each with realistic `material` density: Steel `7.85 g/cm³`, Polyurethane `1.20 g/cm³`).
- **Mates**:
  - `mounting-plate`: Fixed `(f)`.
  - `concentric(fork swivel bore, plate swivel stud)` + `coincident(fork top, plate bottom)` → swivel fork has **1 rotational DOF** around Z.
  - `concentric(wheel bore, fork axle bore)` + `width(wheel left/right faces, fork inner leg faces)` → wheel centered symmetrically between fork legs with **1 spin DOF**!
  - `concentric(axle bolt, fork bore)` + `coincident(bolt head, fork outer leg)` + `concentric(nut, bolt)` + `coincident(nut, opposite fork outer leg)`.
- **Verify**: `piton_check_interference` → `0` clashes; inspect `totalMassGrams` and `centerOfMass` (`centerOfMassBasis: "mass"`).

---

## Recipe 3: Bolted Flange Coupling (Circular Patterns + BOM + Exploded View + 16-Solid STEP)

- **Parts**: `Pipe Flange` (revolved hub + flange with 6 bolt holes on bolt circle), `Gasket Ring`, `M8 Hex Bolt`, `M8 Hex Nut`.
- **Operations**:
  - `insert` `flange-a` `(f)`, `gasket`, `flange-b`, seed `bolt-1`, seed `nut-1`.
  - Mate `flange-a ↔ gasket ↔ flange-b` (`concentric` bores + `coincident` mating faces + `concentric` on 1 bolt hole to clock alignment).
  - Mate seed `bolt-1` & `nut-1` into bolt hole #1.
  - `circularPattern`: 6× `bolt-1` around `flange-a` center bore (`360°`, `equalSpacing: true`) + 6× `nut-1`.
  - `explodeStep` sequence: pull `nut-1` (pattern follows!), pull `bolt-1`, pull `flange-b`, pull `gasket`.
- **Verify**: `16` total instances, 4-row BOM (`2× Flange`, `1× Gasket`, `6× Bolt`, `6× Nut`), `0` clashes across `120` pairs, `piton_set_exploded_view(1.0)`, `16`-solid STEP export.

---

## Recipe 4: Crank-Slider / Piston Mechanism (Closed-Loop Kinematics + Limit/Slot Mates + Conflict Detection)

- **Parts**: `Cylinder Block` `(f)` (crank journal + vertical cylinder bore), `Crank Arm` (crank bore + crankpin offset `R = 25 mm`), `Connecting Rod` (big end + small end, center distance `L = 75 mm`), `Piston` (cylinder OD + wrist-pin bore), `Wrist Pin`.
- **Mates (Closed Kinematic Loop)**:
  - `crank` ↔ `block`: `concentric` crank journal + `coincident` axial face (`1 DOF` rotation).
  - `conrod` ↔ `crank`: `concentric` big-end bore on crankpin + `coincident` cheek face.
  - `piston` ↔ `block`: `concentric` piston OD in cylinder bore (axial translation + spin; add `parallel` planar face to lock piston spin).
  - `piston` ↔ `conrod`: `concentric` wrist-pin bore on conrod small end (closes the 4-bar kinematic loop!).
- **Verify**:
  - Drive `piton_drive_motion(mode: "rotate", occurrenceId: "crank", value: θ)` across `0° → 360°`: piston Z height tracks exact analytical slider kinematics `z(θ) = R·cos(θ) + √(L² - R²·sin²(θ))` to `< 0.01 mm` residual!
  - Adding a contradictory mate triggers MateXpert minimal conflict-set diagnostics (`overDefined: true`, `conflicts[]`).

---

## Recipe 5: Nested Bench Vise (Rigid Sub-Assembly + Screw Mate + Limit Distance + Clearance + Multi-Color Section View)

- **Sub-Assembly (`Movable Jaw Sub-Assembly`)**:
  - Leaf Parts: `Movable Jaw` (with guide rod bores + lead-screw threaded bore), `Jaw Plate` (hardened clamping face), `2× Plate Mounting Screws` (or linear-patterned).
  - Mated and committed as its own standalone Assembly document.
- **Top-Level Assembly (`Bench Vise`)**:
  - `base` (`Stationary Vise Base`, Fixed `(f)`) with fixed jaw tower, 2 parallel guide bores, and lead-screw journal bore.
  - `fixed-plate` (`Jaw Plate`) mated flush onto `base` fixed jaw face.
  - `guide-rod-1`, `guide-rod-2` (`Guide Rod`) mated concentrically into `base` guide bores.
  - `jaw-sub` (**Nested Rigid Sub-Assembly**, `flexible: false`):
    - `concentric(jaw-sub::jaw guide bore 1, guide-rod-1)` + `concentric(jaw-sub::jaw guide bore 2, guide-rod-2)` → constrains Movable Jaw Sub-Assembly to pure 1-DOF linear slide along the guide rods!
    - `limitDistance(jaw-sub::jaw-plate clamping face, fixed-plate clamping face, minMm: 4, maxMm: 48)` → hard physical stops preventing jaw collision or over-travel.
  - `lead-screw` (`Lead Screw + Handle`):
    - `concentric(lead-screw journal, base screw bore)` + `coincident(lead-screw thrust collar, base front face)` → pure 1-DOF rotation around the screw axis.
    - **`screw` Mate**: `a = lead-screw shaft`, `b = jaw-sub::jaw screw bore`, `pitchMmPerRev: 4`, `reverse: false`.
- **Verify**:
  1. `piton_drive_motion({ mode: "rotate", occurrenceId: "lead-screw", value: 360 })` → entire `jaw-sub` (Movable Jaw + Jaw Plate + Mounting Screws) translates **exactly `4.000 mm`** (`720°` → `8.000 mm`) and stops cleanly at `limitDistance` bounds!
  2. `piton_check_interference` → `0` clashes.
  3. `piton_measure_clearance({ occurrenceAId: "fixed-plate", occurrenceBId: "jaw-sub::jaw-plate" })` → returns exact OCCT jaw opening gap in mm and renders the glowing lime-green witness line.
  4. `piton_set_section_view({ enabled: true, plane: "XZ", offset: 0 })` → slices lengthwise through the Base, Lead Screw, Guide Rods, and Nested Movable Jaw Sub-Assembly with distinct solid stencil cap colors per component.
  5. `piton_export_step` → exports every leaf solid (including sub-assembly children) in a single AP214 STEP compound.

### Gear Mate Tip (`mateKind: "gear"`)
Mount two spur gears (`gear-a`, `gear-b`) on parallel fixed pins via `concentric` + `coincident` mates, then add:
```json
{
  "kind": "mate",
  "id": "mate-gear",
  "name": "2:1 Spur Gear Mesh",
  "mateKind": "gear",
  "a": { "occurrenceId": "gear-a", "faceId": "face-bore-a" },
  "b": { "occurrenceId": "gear-b", "faceId": "face-bore-b" },
  "ratio": 2,
  "reverse": false
}
```
Driving `gear-a` by `+90°` rotates `gear-b` by `-180°` (opposing spur mesh; set `reverse: true` for `+180°` same-direction belt/internal gear mesh).

---

## Recipe 6: Parametric Modular Cuboid Frame (20-ft ISO Shipping Container Benchmark)

Standard blueprint for any parametric rectangular cuboid frame (e.g. 20-ft ISO container `6,058 × 2,438 × 2,591 mm`, 12 rectangular hollow-section tubes + 8 standardized 3-way corner connectors = 20 leaf components) with **zero hardcoded positions**, **zero clashes**, **exact connectivity (`12×2` / `8×3`)**, and **atomic single-call parametric regeneration**.

### 1. Project Global Parameters (Single Source of Truth)
Define via `piton_set_parameters` BEFORE creating Parts:
- Primary inputs: `frame_X = 6058`, `frame_Y = 2438`, `frame_Z = 2591`, `tube_W = 100`, `tube_H = 100`, `wall_t = 3`, `insert_depth = 120`, `clearance = 0.5`, `conn_wall = 12`.
- Derived equations:
  - `sock_W = tube_W + 2 * clearance`, `sock_H = tube_H + 2 * clearance`
  - `core_size = max(tube_W, tube_H) + 2 * (conn_wall + clearance)`
  - `arm_len = core_size + insert_depth`
  - `inner_W = tube_W - 2 * wall_t`, `inner_H = tube_H - 2 * wall_t`
  - `cut_X = frame_X - 2 * (core_size + clearance)`, `cut_Y = frame_Y - 2 * (core_size + clearance)`, `cut_Z = frame_Z - 2 * (core_size + clearance)`
  - `span_X = frame_X - core_size`, `span_Y = frame_Y - core_size`, `span_Z = frame_Z - core_size`

### 2. Four Reusable Parameter-Bound Parts
Model and commit each unique Part **once** (binding dimensions via `paramExprs`):
1. **`Corner Connector 3-Way`** (standardized single Part, reused at all 8 vertices via proper $SO(3)$ rotations):
   - Core cube `[0..core_size] × [0..core_size] × [0..core_size]` (`e-core`, `XY` rect + extrude).
   - Three orthogonal sleeve bosses (`+X` on `YZ` offset `core_size`, `+Y` on `XZ` offset `-arm_len`, `+Z` on `XY` offset `core_size`, length `insert_depth`) and three concentric socket cuts (`sock_W × sock_H` centered at `[conn_wall, conn_wall]`, depth `insert_depth + 2`).
   - Outer reference faces on `e-core`: `-X`, `-Y`, `-Z` (meet at `[0, 0, 0]`). Inner socket stop faces on `e-sock-x/y/z`: normals `+X`, `+Y`, `+Z` respectively.
2. **`Tube X (Longitudinal)`**: `YZ` hollow RHS (`tube_W × tube_H`, wall `wall_t`) extruded `+X` by `cut_X`.
3. **`Tube Y (Transverse)`**: `XZ` hollow RHS extruded `direction: "reverse"` (`+Y`) by `cut_Y`.
4. **`Tube Z (Vertical)`**: `XY` hollow RHS extruded `+Z` by `cut_Z`.

### 3. Verified 8-Vertex Proper $SO(3)$ Corner Rotation Table (`det = +1`)
Every corner instance uses the **same** `Corner Connector 3-Way` Part under a proper rigid rotation (`det(R) = +1`). **NEVER hand-guess mirror reflections (`det = -1`)** — rigid bodies only permit proper rotations!

| Vertex ID | Corner Position | Euler XYZ `rotationDeg` | Local Outer Faces (`-X, -Y, -Z`) → World Normals | Local Sockets (`+X, +Y, +Z`) → World |
|---|---|---|---|---|
| `c000` (Fixed) | `(0, 0, 0)` | `[0, 0, 0]` | `-X→-X`, `-Y→-Y`, `-Z→-Z` | `+X→+X`, `+Y→+Y`, `+Z→+Z` |
| `c100` | `(X, 0, 0)` | `[0, 0, 90]` | `-X→-Y`, `-Y→+X`, `-Z→-Z` | `+X→+Y`, `+Y→-X`, `+Z→+Z` |
| `c010` | `(0, Y, 0)` | `[0, 0, -90]` | `-X→+Y`, `-Y→-X`, `-Z→-Z` | `+X→-Y`, `+Y→+X`, `+Z→+Z` |
| `c110` | `(X, Y, 0)` | `[0, 0, 180]` | `-X→+X`, `-Y→+Y`, `-Z→-Z` | `+X→-X`, `+Y→-Y`, `+Z→+Z` |
| `c001` | `(0, 0, Z)` | `[0, 90, 0]` | `-X→+Z`, `-Y→-Y`, `-Z→-X` | `+X→-Z`, `+Y→+Y`, `+Z→+X` |
| `c101` | `(X, 0, Z)` | `[-90, 0, 90]` | `-X→+Z`, `-Y→+X`, `-Z→-Y` | `+X→-Z`, `+Y→-X`, `+Z→+Y` |
| `c011` | `(0, Y, Z)` | `[90, 0, -90]` | `-X→+Z`, `-Y→-X`, `-Z→+Y` | `+X→-Z`, `+Y→+X`, `+Z→-Y` |
| `c111` | `(X, Y, Z)` | `[0, -90, 180]` | `-X→+Z`, `-Y→+Y`, `-Z→+X` | `+X→-Z`, `+Y→-Y`, `+Z→-X` |

### 4. Recommended Compact Assembly Topology (11 Solver Bodies + 30 Mates + 3 Parametric Patterns = 20 Leaf Components)
Prefer **11 solver inserts + 3 parameter-bound 2×2 `linearPattern` operations (~30 mates)** instead of 20 separate inserts with 57 hand-authored mates:
1. **Inserts (11)**: `c000` (`fixed: true`), `c100`, `c010`, `c110`, `c001`, `c101`, `c011`, `c111` + 3 seed tubes `tx1`, `ty1`, `tz1`.
2. **Seed Tube Mates (9)**: Mate each seed tube into `c000`'s orthogonal `+X`, `+Y`, `+Z` sockets using 1 `distance` (`paramExprs: { distanceMm: "clearance" }`, `alignment: "anti-aligned"`) to the socket stop + 2 `width` mates centering the tube between the socket walls.
3. **Adjacent Corner Mates (9)**:
   - `c100` onto far `+X` end of `tx1`: `distance` (`cSockYStop` ↔ `txPosX`, `clearance`, `anti-aligned`) + `coincident` (`cOuterNegX` ↔ `c000.cOuterNegY`, `aligned`) + `coincident` (`cOuterNegZ` ↔ `c000.cOuterNegZ`, `aligned`).
   - `c010` onto far `+Y` end of `ty1`: `distance` (`cSockXStop` ↔ `tyPosY`, `clearance`, `anti-aligned`) + `coincident` (`cOuterNegY` ↔ `c000.cOuterNegX`, `aligned`) + `coincident` (`cOuterNegZ` ↔ `c000.cOuterNegZ`, `aligned`).
   - `c001` onto far `+Z` end of `tz1`: `distance` (`cSockXStop` ↔ `tzPosZ`, `clearance`, `anti-aligned`) + `coincident` (`cOuterNegZ` ↔ `c000.cOuterNegX`, `aligned`) + `coincident` (`cOuterNegY` ↔ `c000.cOuterNegY`, `aligned`).
4. **Remaining 4 Corners via Outer Boundary Plane Flush Mates (12)**:
   - `c110`: `(-X ↔ c100.-Y)`, `(-Y ↔ c010.-X)`, `(-Z ↔ c000.-Z)` (all `aligned`).
   - `c101`: `(-Y ↔ c100.-Y)`, `(-Z ↔ c000.-Y)`, `(-X ↔ c001.-X)` (all `aligned`).
   - `c011`: `(-Y ↔ c000.-X)`, `(-Z ↔ c010.-X)`, `(-X ↔ c001.-X)` (all `aligned`).
   - `c111`: `(-Z ↔ c100.-Y)`, `(-Y ↔ c010.-X)`, `(-X ↔ c001.-X)` (all `aligned`).
5. **Three 2×2 Parameter-Bound `linearPattern` Ops** → expands 3 seed tubes to all 12 tubes (`20` total leaf components):
   - `pat-tx`: `seedOccurrenceIds: ["tx1"]`, `direction1: [0,1,0]`, `count1: 2`, `direction2: [0,0,1]`, `count2: 2`, `paramExprs: { spacing1Mm: "span_Y", spacing2Mm: "span_Z" }`.
   - `pat-ty`: `seedOccurrenceIds: ["ty1"]`, `direction1: [1,0,0]`, `count1: 2`, `direction2: [0,0,1]`, `count2: 2`, `paramExprs: { spacing1Mm: "span_X", spacing2Mm: "span_Z" }`.
   - `pat-tz`: `seedOccurrenceIds: ["tz1"]`, `direction1: [1,0,0]`, `count1: 2`, `direction2: [0,1,0]`, `count2: 2`, `paramExprs: { spacing1Mm: "span_X", spacing2Mm: "span_Y" }`.
6. **Explode Steps**: Pull top corners `[c001, c101, c011, c111]` along `[0, 0, 1]` (`450 mm`) and `+X` corners `[c100, c110, c101, c111]` along `[1, 0, 0]` (`450 mm`).

### 5. Mandatory Verification Checklist (Before Completing)
1. **Solver Health**: Inspect `piton_propose_assembly` output — NEVER commit if `overDefined === true` or `conflicts.length > 0`! If any `det = -1` mirror-reflection diagnostic appears, flip the offending mate alignment or fix the face pairing per the table above and re-propose until `overDefined === false`, `conflicts.length === 0`, `maxResidualMm < 0.01`, and `maxResidualDeg < 0.05`.
2. **Interference**: Run `piton_check_interference` → assert **`0` clashes** across all `190` pairs.
3. **Validation Report & Cut List**: Run `piton_assembly_report` → verify exact external bounds (`6,058 × 2,438 × 2,591 mm`), `20` leaf components, Cut List (`4× cut_X`, `4× cut_Y`, `4× cut_Z`, `8× Corner Connector`), and connectivity (`12` tubes × `2` connectors, `8` connectors × `3` tubes).
4. **Deliverables & Visual Proof**: Commit via `piton_commit_preview`, export multi-body AP214 STEP (`piton_export_step`, `20` solids), export ISO A3 orthographic drawing (`piton_export_drawing`), and visually confirm via `piton_capture_viewport`.

---

## Recipe 7: Modular Sub-Assembly Frame + Incremental Patching (`piton_patch_assembly`) + Deterministic Acceptance Gate (`piton_verify_acceptance`)

Standard blueprint for complex multi-wall structural frames (`>~12` members, e.g., sloped-roof U-channel + SHS studio structures with clear window/door openings, drop-on tongue nodes, and strict member inventories).

### 1. Stage 0 — Clean-Slate Batch Audit (Tab-Free)
Before creating or editing Parts, read the full uploaded spec from `ATTACHED_FILES` / `PROJECT_ATTACHMENTS` and inspect all existing project documents in **one** compact tab-free call instead of switching tabs one-by-one:

```json
// piton_inspect_part
{
  "projectId": "<project-uuid>",
  "documentIds": [
    "<existing-part-uuid-1>",
    "<existing-part-uuid-2>",
    "<existing-assembly-uuid-1>"
  ],
  "compact": true
}
```

Classify every existing document explicitly as **reuse**, **modify/rename**, or **retire** (add retired/superseded names into `forbiddenNames` so they can never sneak into the final Master Assembly).

### 2. Stage 3 — Modular Rigid Sub-Assembly Decomposition
Rather than cramming 35–50 leaf parts and 120+ mates into one monolithic assembly:
1. Build and commit **one Sub-Assembly per structural plane/module**:
   - `Low Wall Sub-Assembly` (sill + header + posts + diagonal U-channel braces)
   - `High Wall Sub-Assembly` (preserving the exact clear doorway/window opening)
   - `Left End Wall Sub-Assembly` & `Right End Wall Sub-Assembly` (sloped top chord + jambs + bracing)
   - `Roof Rafters Sub-Assembly` (parametric pitched rafters seating onto drop-on tongues)
2. Compose them in the **Master Assembly** as Rigid Sub-Assemblies (`flexible: false`), mating outer datum faces via nested `"subId::childId"` paths and passing `includeFaces: false` during iterative tuning:

```json
// piton_propose_assembly (initial master composition)
{
  "projectId": "<project-uuid>",
  "includeFaces": false,
  "operations": [
    {
      "kind": "insert",
      "id": "low-wall",
      "name": "Low Wall Sub-Assembly",
      "partId": "<low-wall-asm-uuid>",
      "fixed": true,
      "flexible": false
    },
    {
      "kind": "insert",
      "id": "high-wall",
      "name": "High Wall Sub-Assembly",
      "partId": "<high-wall-asm-uuid>",
      "fixed": false,
      "flexible": false,
      "transform": { "translationMm": [0, 2338, 0], "rotationDeg": [0, 0, 0] }
    },
    {
      "kind": "mate",
      "id": "mate-hw-z0",
      "name": "High Wall Flush Z=0",
      "mateKind": "coincident",
      "a": { "occurrenceId": "high-wall::sill-beam", "faceId": "<neg-z-face>" },
      "b": { "occurrenceId": "low-wall::sill-beam", "faceId": "<neg-z-face>" },
      "alignment": "aligned"
    },
    {
      "kind": "mate",
      "id": "mate-hw-x0",
      "name": "High Wall Align X=0",
      "mateKind": "coincident",
      "a": { "occurrenceId": "high-wall::post-left", "faceId": "<neg-x-face>" },
      "b": { "occurrenceId": "low-wall::post-left", "faceId": "<neg-x-face>" },
      "alignment": "aligned"
    },
    {
      "kind": "mate",
      "id": "mate-hw-span-y",
      "name": "Master Width Y Envelope",
      "mateKind": "distance",
      "a": { "occurrenceId": "high-wall::post-left", "faceId": "<pos-y-face>" },
      "b": { "occurrenceId": "low-wall::post-left", "faceId": "<neg-y-face>" },
      "distanceMm": 2438,
      "alignment": "anti-aligned",
      "paramExprs": { "distanceMm": "frame_Y" }
    }
  ]
}
```

### 3. Stage 4a — Incremental Patching (`piton_patch_assembly`)
When retiring an obsolete connector, nudging a clearance offset, or adding a missing diagonal brace, use **`piton_patch_assembly`** (compact `includeFaces: false` by default) instead of resending the entire `operations[]` array:

```json
// piton_patch_assembly
{
  "projectId": "<project-uuid>",
  "baseSource": "staged_or_committed",
  "includeFaces": false,
  "removeOperationIds": ["legacy-socket-1", "mate-legacy-socket-1"],
  "updateOperations": [
    {
      "kind": "mate",
      "id": "mate-hw-span-y",
      "name": "Master Width Y Envelope",
      "mateKind": "distance",
      "a": { "occurrenceId": "high-wall::post-left", "faceId": "<pos-y-face>" },
      "b": { "occurrenceId": "low-wall::post-left", "faceId": "<neg-y-face>" },
      "distanceMm": 2438,
      "alignment": "anti-aligned",
      "paramExprs": { "distanceMm": "frame_Y" }
    }
  ],
  "addOperations": [
    {
      "kind": "insert",
      "id": "roof-sub",
      "name": "Roof Rafters Sub-Assembly",
      "partId": "<roof-asm-uuid>",
      "fixed": false,
      "flexible": false,
      "transform": { "translationMm": [0, 0, 2400], "rotationDeg": [0, 0, 0] }
    }
  ]
}
```

### 4. Stage 4b — Deterministic Acceptance Gate (`piton_verify_acceptance`)
Run **`piton_verify_acceptance`** against your Stage 0 Acceptance Contract before committing. Never finalize until **`passed === true`**:

```json
// piton_verify_acceptance
{
  "projectId": "<project-uuid>",
  "envelopeMm": { "x": 6058, "y": 2438, "z": 2850, "toleranceMm": 2 },
  "maxInterferences": 0,
  "maxDisconnectedMembers": 0,
  "requireZeroOverDefined": true,
  "requiredMembers": [
    {
      "label": "Primary 100x100 U-Channel Beams",
      "profile": "u-channel",
      "sectionMm": [100, 100],
      "sectionToleranceMm": 1,
      "minQty": 4
    },
    {
      "label": "80x80 U-Channel Diagonal Braces",
      "profile": "u-channel",
      "sectionMm": [80, 80],
      "sectionToleranceMm": 1,
      "qty": 10
    },
    {
      "label": "100x100 SHS Structural Columns",
      "profile": "shs",
      "sectionMm": [100, 100],
      "sectionToleranceMm": 1,
      "minQty": 6
    }
  ],
  "forbiddenNames": ["Closed_Socket", "Legacy_Connector", "Superseded"]
}
```

- If `passed === false`, inspect `checks[].offendingOccurrenceIds` (exact clashing pairs, floating-end members, profile/section mismatches, or stray forbidden names), fix them via `piton_patch_assembly` (or Part edits), and re-run `piton_verify_acceptance` until `passed === true`.

### 5. Stage 4c & Stage 5 — 6-Elevation Contact Sheet, Commit & 6-View Drawing
1. **1-Call Visual Audit (all 6 elevations in one image)**:
   ```json
   // piton_capture_viewport
   { "projectId": "<project-uuid>", "preset": "orthographic_sheet" }
   ```
   Verify every elevation (`FRONT`, `BACK`, `LEFT`, `RIGHT`, `TOP`, `ISOMETRIC`) for clear openings, bracing geometry, and drop-on tongue seating.
2. **Commit verified preview**:
   ```json
   // piton_commit_preview
   { "projectId": "<project-uuid>", "proposalKey": "<proposalKey>" }
   ```
3. **Export 6-View Untruncated 2D Drawing & Multi-Body STEP**:
   ```json
   // piton_export_drawing
   {
     "projectId": "<project-uuid>",
     "layout": "6-view",
     "includeHidden": true,
     "includeBom": true,
     "units": "mm"
   }
   ```
   Optionally follow with `piton_export_step` or `piton_export_stl` (`mode: "per_part"`, `scale: "1:40"` for tabletop printable kits).
