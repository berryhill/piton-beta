# Piton Battle-Tested Modeling Recipes

Copy and adapt these live-verified OpenCASCADE JSON payloads with `piton_propose_features` or `piton preview --file action.json`.

---

## Recipe 1: 1" × 1" Three-Way 90° Square-Tube Corner Connector (Steel, Grounded on `Z = 0`)

Fits standard `1.00"` (`25.4 mm`) square steel tubing with `0.3 mm` slip clearance per side (`26.0 mm` socket ID), `4.0 mm` wall (`34.0 mm` outer sleeve), `45 mm` socket depth along `+X`, `+Y`, and `+Z`, and `M6` (`6.6 mm`) cross-bolt holes centered through each sleeve. Sits cleanly flush on the **`Z = 0`** build grid (`X ∈ [-17, 62]`, `Y ∈ [-17, 62]`, `Z ∈ [0, 79]`).

> **Coordinate note**: `rectangle` profiles are lower-left corner-anchored (`origin: [-17, -17]` on `XY` centers X/Y while `offset: 0` grounds the bottom at `Z = 0`; on `YZ`/`XZ`, `v` is `+Z` so `origin: [-17, 0]` spans `Z ∈ [0, 34]`), while `circle` profiles are center-anchored at `origin`.

```json
{
  "type": "steps",
  "steps": [
    {
      "type": "feature",
      "profiles": [
        { "id": "hubAndZ", "name": "Hub and Z sleeve", "kind": "rectangle", "plane": "XY", "origin": [-17, -17], "width": 34, "height": 34 }
      ],
      "command": { "type": "extrude", "units": "mm", "profileId": "hubAndZ", "distance": 79, "direction": "forward", "endCondition": "blind" }
    },
    {
      "type": "feature",
      "profiles": [
        { "id": "legXOuter", "name": "X sleeve outer", "kind": "rectangle", "plane": "YZ", "offset": 17, "origin": [-17, 0], "width": 34, "height": 34 }
      ],
      "command": { "type": "extrude", "units": "mm", "profileId": "legXOuter", "targetBodyId": "extrude1", "operation": "add", "distance": 45, "direction": "forward", "endCondition": "blind" }
    },
    {
      "type": "feature",
      "profiles": [
        { "id": "legYOuter", "name": "Y sleeve outer", "kind": "rectangle", "plane": "XZ", "offset": -17, "origin": [-17, 0], "width": 34, "height": 34 }
      ],
      "command": { "type": "extrude", "units": "mm", "profileId": "legYOuter", "targetBodyId": "extrude2", "operation": "add", "distance": 45, "direction": "reverse", "endCondition": "blind" }
    },
    {
      "type": "feature",
      "profiles": [
        { "id": "legZSocket", "name": "Z socket", "kind": "rectangle", "plane": "XY", "offset": 79, "origin": [-13, -13], "width": 26, "height": 26 }
      ],
      "command": { "type": "extrude", "units": "mm", "profileId": "legZSocket", "targetBodyId": "extrude3", "operation": "cut", "distance": 45, "direction": "reverse", "endCondition": "blind" }
    },
    {
      "type": "feature",
      "profiles": [
        { "id": "legXSocket", "name": "X socket", "kind": "rectangle", "plane": "YZ", "offset": 62, "origin": [-13, 4], "width": 26, "height": 26 }
      ],
      "command": { "type": "extrude", "units": "mm", "profileId": "legXSocket", "targetBodyId": "extrude4", "operation": "cut", "distance": 45, "direction": "reverse", "endCondition": "blind" }
    },
    {
      "type": "feature",
      "profiles": [
        { "id": "legYSocket", "name": "Y socket", "kind": "rectangle", "plane": "XZ", "offset": -62, "origin": [-13, 4], "width": 26, "height": 26 }
      ],
      "command": { "type": "extrude", "units": "mm", "profileId": "legYSocket", "targetBodyId": "extrude5", "operation": "cut", "distance": 45, "direction": "forward", "endCondition": "blind" }
    },
    {
      "type": "feature",
      "profiles": [
        { "id": "pinZ", "name": "Z M6 cross-hole", "kind": "circle", "plane": "YZ", "offset": -25, "origin": [0, 56.5], "diameter": 6.6 }
      ],
      "command": { "type": "extrude", "units": "mm", "profileId": "pinZ", "targetBodyId": "extrude6", "operation": "cut", "distance": 50, "direction": "forward", "endCondition": "blind" }
    },
    {
      "type": "feature",
      "profiles": [
        { "id": "pinX", "name": "X M6 cross-hole", "kind": "circle", "plane": "XY", "offset": -5, "origin": [39.5, 0], "diameter": 6.6 }
      ],
      "command": { "type": "extrude", "units": "mm", "profileId": "pinX", "targetBodyId": "extrude7", "operation": "cut", "distance": 44, "direction": "forward", "endCondition": "blind" }
    },
    {
      "type": "feature",
      "profiles": [
        { "id": "pinY", "name": "Y M6 cross-hole", "kind": "circle", "plane": "XY", "offset": -5, "origin": [0, 39.5], "diameter": 6.6 }
      ],
      "command": { "type": "extrude", "units": "mm", "profileId": "pinY", "targetBodyId": "extrude8", "operation": "cut", "distance": 44, "direction": "forward", "endCondition": "blind" }
    },
    {
      "type": "feature",
      "profiles": [],
      "command": { "type": "material", "units": "mm", "materialName": "Plain Carbon Steel", "densityGPerCm3": 7.85 }
    }
  ]
}
```

> **Tip**: Notice how `XZ` has normal `[0, -1, 0]` (`u = +X, v = +Z`), so `offset: -16.9` sits at `Y = +16.9`, `direction: "reverse"` adds toward `+Y`, and `direction: "forward"` cuts toward `-Y`.

---

## Recipe 2: Mounting Plate with Center Bore & Corner Fillets

Clean single-body plate (`80 × 50 × 10 mm`) with `Ø20 mm` center through-bore and `R5 mm` perimeter corner fillets.

```json
{
  "type": "steps",
  "steps": [
    {
      "type": "feature",
      "profiles": [
        {
          "id": "plateRect",
          "name": "Plate base",
          "kind": "rectangle",
          "plane": "XY",
          "width": 80,
          "height": 50,
          "sketchIntent": {
            "constraints": [
              { "id": "c1", "kind": "origin" },
              { "id": "c2", "kind": "dimension", "target": "width", "value": 80 },
              { "id": "c3", "kind": "dimension", "target": "height", "value": 50 }
            ]
          }
        }
      ],
      "command": { "type": "extrude", "units": "mm", "profileId": "plateRect", "distance": 10, "direction": "forward", "endCondition": "blind" }
    },
    {
      "type": "feature",
      "profiles": [],
      "command": { "type": "hole", "units": "mm", "bodyId": "extrude1", "x": 0, "y": 0, "diameter": 20, "xRef": "centerX", "yRef": "centerY" }
    },
    {
      "type": "feature",
      "profiles": [],
      "command": { "type": "fillet", "units": "mm", "bodyId": "extrude1", "edgeSet": "verticalOuterPerimeter", "radius": 5 }
    },
    {
      "type": "feature",
      "profiles": [],
      "command": { "type": "material", "units": "mm", "materialName": "6061-T6 Aluminum", "densityGPerCm3": 2.7 }
    }
  ]
}
```

---

## Recipe 3: Revolved Flanged Hub + Body Mirror

Build one half of a symmetric flanged pulley via `physicalRevolve` on `XZ` around the `Z` axis, then mirror the full body across `XY`.

```json
{
  "type": "steps",
  "steps": [
    {
      "type": "feature",
      "profiles": [
        {
          "id": "pulleyHalf",
          "name": "Pulley half section",
          "kind": "polygon",
          "plane": "XZ",
          "vertices": [[10, 0], [32, 0], [32, 6], [24, 6], [24, 18], [16, 18], [16, 24], [10, 24]]
        }
      ],
      "command": {
        "type": "physicalRevolve",
        "units": "mm",
        "profileId": "pulleyHalf",
        "axis": { "origin": [0, 0, 0], "direction": [0, 0, 1] },
        "angleDegrees": 360
      }
    },
    {
      "type": "feature",
      "profiles": [],
      "command": { "type": "bodyMirror", "units": "mm", "targetBodyId": "revolve1", "plane": "XY" }
    },
    {
      "type": "feature",
      "profiles": [],
      "command": { "type": "material", "units": "mm", "materialName": "Acetal (POM)", "densityGPerCm3": 1.41 }
    }
  ]
}
```

---

## Recipe 4: Two-Stage B-rep Workflow (Base Solid → Inspect Faces/Edges → Shell + Edge Fillet + Hole Wizard)

Features that target exact B-rep faces or edges (`shell`, `edgeFillet`, `edgeChamfer`, `holeWizard` on `brepFace`) work best in two turns:

1. **Turn 1**: Propose & commit the base solid (e.g., an `80 × 60 × 40 mm` enclosure block `extrude1`), then call `piton_inspect_part`.
2. **Turn 2**: From `inspect.brepFaces`, pick the top face (`normal ≈ [0, 0, 1]`, `witnessPoint.z ≈ 40`) for `shell.removedFaces` and the bottom face (`normal ≈ [0, 0, -1]`) for a thicker floor override, and pick vertical perimeter edges from `inspect.brepEdges` for `edgeFillet`:
   ```json
   {
     "type": "steps",
     "steps": [
       {
         "type": "feature",
         "profiles": [],
         "command": {
           "type": "shell",
           "units": "mm",
           "targetBodyId": "extrude1",
           "defaultThickness": 3,
           "removedFaces": [
             { "faceId": "<topFace.id>", "surfaceKind": "plane", "witnessPoint": [0, 0, 40], "normal": [0, 0, 1] }
           ],
           "faceOverrides": [
             {
               "face": { "faceId": "<bottomFace.id>", "surfaceKind": "plane", "witnessPoint": [0, 0, 0], "normal": [0, 0, -1] },
               "thickness": 6
             }
           ]
         }
       },
       {
         "type": "feature",
         "profiles": [],
         "command": { "type": "material", "units": "mm", "materialName": "ABS", "densityGPerCm3": 1.02 }
       }
     ]
   }
   ```
3. **Verify internal walls**: call `piton_set_section_view` (`{ "enabled": true, "plane": "XZ", "offset": 0 }`) and `piton_capture_viewport` (`{ "preset": "isometric" }`), then turn section view off when done.

---

## Recipe 5: Structural Rib on an L-Bracket

Add a diagonal stiffener rib between an L-bracket's base (`XY`) and upright wall (`YZ`) using an open single-line `analyticSketch` on the `XZ` midplane:

```json
{
  "type": "feature",
  "profiles": [
    {
      "id": "ribSketch",
      "name": "Center rib line",
      "kind": "analyticSketch",
      "plane": "XZ",
      "entities": [
        { "id": "r1", "kind": "line", "start": [10, 42], "end": [42, 10] }
      ],
      "contours": [
        { "id": "c1", "entityIds": ["r1"], "open": true }
      ],
      "constructionAxes": [],
      "trims": [],
      "dimensions": []
    }
  ],
  "command": {
    "type": "rib",
    "units": "mm",
    "targetBodyId": "extrude1",
    "profileId": "ribSketch",
    "contourId": "c1",
    "thickness": 6,
    "side": "both"
  }
}
```

---

## Recipe 6: Parametric Unlipped U-Channel (`polygon` + `paramExprs` + `extrude`, Grounded on `Z = 0`)

Model an **unlipped structural steel U-channel** using a single 8-vertex counter-clockwise `polygon` profile extruded along the member axis. Because the polygon has 8 orthogonal corners and 2 consecutive reflex interior corners, Piton's Cut List & Acceptance Gate (`src/assembly/reports.ts`) automatically classifies it as **`profileKind: "u-channel"`** with exact section width, height, and wall thickness.

### Variant A: `100 × 100 × 6 mm` Heavy U-Channel (Open Mouth Facing `+Z`, Grounded on `Z_min = 0`)

- Global Parameters (`piton_set_parameters`): `u100_w = 100`, `u100_h = 100`, `u100_t = 6`, `u100_len = 2400`
- Internal clear cavity: `88 mm` wide (`u100_w - 2 * u100_t`) × `94 mm` deep (`u100_h - u100_t`).
- Grounded flush on `Z = 0` (`YZ` workplane maps `u = +Y`, `v = +Z`, so `min(v) = 0` → `X ∈ [0, 2400]`, `Y ∈ [0, 100]`, `Z ∈ [0, 100]`).

```json
{
  "type": "steps",
  "steps": [
    {
      "type": "feature",
      "profiles": [
        {
          "id": "u100Profile",
          "name": "100x100x6 Unlipped U-Channel Section",
          "kind": "polygon",
          "plane": "YZ",
          "vertices": [
            [0, 0],
            [100, 0],
            [100, 100],
            [94, 100],
            [94, 6],
            [6, 6],
            [6, 100],
            [0, 100]
          ],
          "paramExprs": {
            "vertices.1.0": "u100_w",
            "vertices.2.0": "u100_w",
            "vertices.2.1": "u100_h",
            "vertices.3.0": "u100_w - u100_t",
            "vertices.3.1": "u100_h",
            "vertices.4.0": "u100_w - u100_t",
            "vertices.4.1": "u100_t",
            "vertices.5.0": "u100_t",
            "vertices.5.1": "u100_t",
            "vertices.6.0": "u100_t",
            "vertices.6.1": "u100_h",
            "vertices.7.1": "u100_h"
          }
        }
      ],
      "command": {
        "type": "extrude",
        "units": "mm",
        "profileId": "u100Profile",
        "distance": 2400,
        "direction": "forward",
        "endCondition": "blind",
        "paramExprs": { "distance": "u100_len" }
      }
    },
    {
      "type": "feature",
      "profiles": [],
      "command": { "type": "material", "units": "mm", "materialName": "Plain Carbon Steel", "densityGPerCm3": 7.85 }
    }
  ]
}
```

### Variant B: `80 × 80 × 6 mm` Secondary / Brace U-Channel (`profileKind: "u-channel"`, Grounded on `Z_min = 0`)

- Global Parameters (`piton_set_parameters`): `u80_w = 80`, `u80_h = 80`, `u80_t = 6`, `u80_len = 1800`
- Internal clear cavity: `68 mm` wide (`80 - 12`) × `74 mm` deep (`80 - 6`) — sized to drop perpendicularly over a `66 mm`-wide Type B tongue (`1.0 mm` weld clearance per side).

```json
{
  "type": "steps",
  "steps": [
    {
      "type": "feature",
      "profiles": [
        {
          "id": "u80Profile",
          "name": "80x80x6 Unlipped U-Channel Section",
          "kind": "polygon",
          "plane": "YZ",
          "vertices": [
            [0, 0],
            [80, 0],
            [80, 80],
            [74, 80],
            [74, 6],
            [6, 6],
            [6, 80],
            [0, 80]
          ],
          "paramExprs": {
            "vertices.1.0": "u80_w",
            "vertices.2.0": "u80_w",
            "vertices.2.1": "u80_h",
            "vertices.3.0": "u80_w - u80_t",
            "vertices.3.1": "u80_h",
            "vertices.4.0": "u80_w - u80_t",
            "vertices.4.1": "u80_t",
            "vertices.5.0": "u80_t",
            "vertices.5.1": "u80_t",
            "vertices.6.0": "u80_t",
            "vertices.6.1": "u80_h",
            "vertices.7.1": "u80_h"
          }
        }
      ],
      "command": {
        "type": "extrude",
        "units": "mm",
        "profileId": "u80Profile",
        "distance": 1800,
        "direction": "forward",
        "endCondition": "blind",
        "paramExprs": { "distance": "u80_len" }
      }
    },
    {
      "type": "feature",
      "profiles": [],
      "command": { "type": "material", "units": "mm", "materialName": "Plain Carbon Steel", "densityGPerCm3": 7.85 }
    }
  ]
}
```

> **Orientation tip**: To open the channel downward (for drop-on roof rafters or top beams seating onto upward-facing tongues) or sideways, rotate in the Assembly via proper `SO(3)` `rotationDeg` OR add one `orientBody` feature with `groundToZ0: true` rather than hand-rewriting polygon coordinates.

---

## Recipe 7: Angled Drop-On Tongue / Multi-Way Structural Node (Type B Perpendicular Seating)

For modular U-channel steel frames, prefer **Type B perpendicular drop-on tongues** over closed axial-slide tubular sockets:
- Closed tubular sleeves require axial slide-in assembly (impossible once frame perimeter nodes are fixed) and trap weld distortion.
- A **Type B drop-on tongue** is an open male tenon sized cleanly for the U-channel's **internal cavity** with uniform weld/assembly clearance (`weld_clear = 1.0 mm` per flange face):
  - For an `80 × 80 × 6 mm` U-channel (`68 mm` clear ID × `74 mm` clear depth): `tongue_w = u80_w - 2 * u80_t - 2 * weld_clear = 66 mm` and `tongue_d = 68 mm` (`< 74 mm` depth, leaving `6 mm` root clearance).
  - For a `100 × 100 × 6 mm` U-channel (`88 mm` clear ID × `94 mm` clear depth): `tongue_w = 86 mm`, `tongue_d = 88 mm`.
- In the Assembly, the open U-channel seats perpendicularly over the tongue with **zero solid interference** using a `width` mate between the channel's inner flange walls and the tongue's side faces plus `coincident` / `distance` (`clearance`) seating mates.

This recipe builds a `Z = 0`-grounded `100 × 100 × 120 mm` structural corner node with **two Type B drop-on tongues**:
1. An **angled rafter/brace tongue** projecting along `+X` at parametric slope `pitch_deg` (e.g., `20°`; Piton's `sin()` / `cos()` take **degrees**!).
2. A **horizontal wall-beam tongue** projecting along `+Y`.

- Global Parameters (`piton_set_parameters`): `node_w = 100`, `node_h = 120`, `u80_w = 80`, `u80_t = 6`, `weld_clear = 1`, `tongue_w = u80_w - 2 * u80_t - 2 * weld_clear` (`66`), `tongue_d = 68`, `tongue_len = 160`, `tongue_z0 = 30`, `pitch_deg = 20`.

```json
{
  "type": "steps",
  "steps": [
    {
      "type": "feature",
      "profiles": [
        {
          "id": "nodeCoreRect",
          "name": "Structural node core",
          "kind": "rectangle",
          "plane": "XY",
          "origin": [0, 0],
          "width": 100,
          "height": 100,
          "paramExprs": { "width": "node_w", "height": "node_w" }
        }
      ],
      "command": {
        "type": "extrude",
        "units": "mm",
        "profileId": "nodeCoreRect",
        "distance": 120,
        "direction": "forward",
        "endCondition": "blind",
        "paramExprs": { "distance": "node_h" }
      }
    },
    {
      "type": "feature",
      "profiles": [
        {
          "id": "angledTonguePoly",
          "name": "Angled Type B drop-on tongue (+X at pitch_deg)",
          "kind": "polygon",
          "plane": "XZ",
          "offset": -17,
          "vertices": [
            [85, 30],
            [249.45, 89.85],
            [226.19, 153.75],
            [61.74, 93.90]
          ],
          "paramExprs": {
            "offset": "-(node_w - tongue_w) / 2",
            "vertices.0.0": "node_w - 15",
            "vertices.0.1": "tongue_z0",
            "vertices.1.0": "node_w - 15 + (tongue_len + 15) * cos(pitch_deg)",
            "vertices.1.1": "tongue_z0 + (tongue_len + 15) * sin(pitch_deg)",
            "vertices.2.0": "node_w - 15 + (tongue_len + 15) * cos(pitch_deg) - tongue_d * sin(pitch_deg)",
            "vertices.2.1": "tongue_z0 + (tongue_len + 15) * sin(pitch_deg) + tongue_d * cos(pitch_deg)",
            "vertices.3.0": "node_w - 15 - tongue_d * sin(pitch_deg)",
            "vertices.3.1": "tongue_z0 + tongue_d * cos(pitch_deg)"
          }
        }
      ],
      "command": {
        "type": "extrude",
        "units": "mm",
        "profileId": "angledTonguePoly",
        "targetBodyId": "extrude1",
        "operation": "add",
        "distance": 66,
        "direction": "reverse",
        "endCondition": "blind",
        "paramExprs": { "distance": "tongue_w" }
      }
    },
    {
      "type": "feature",
      "profiles": [
        {
          "id": "horizTongueRect",
          "name": "Horizontal Type B drop-on tongue (+Y)",
          "kind": "rectangle",
          "plane": "YZ",
          "offset": 17,
          "origin": [85, 30],
          "width": 175,
          "height": 68,
          "paramExprs": {
            "offset": "(node_w - tongue_w) / 2",
            "origin.0": "node_w - 15",
            "origin.1": "tongue_z0",
            "width": "tongue_len + 15",
            "height": "tongue_d"
          }
        }
      ],
      "command": {
        "type": "extrude",
        "units": "mm",
        "profileId": "horizTongueRect",
        "targetBodyId": "extrude2",
        "operation": "add",
        "distance": 66,
        "direction": "forward",
        "endCondition": "blind",
        "paramExprs": { "distance": "tongue_w" }
      }
    },
    {
      "type": "feature",
      "profiles": [],
      "command": { "type": "material", "units": "mm", "materialName": "Plain Carbon Steel", "densityGPerCm3": 7.85 }
    }
  ]
}
```

> **Boolean robustness note**: Both tongues intentionally embed `15 mm` into the `nodeCoreRect` block (`node_w - 15`) so OCCT `BRepAlgoAPI_Fuse` produces a clean single manifold solid with zero coplanar-face degeneracy, while `XZ` `offset: -(node_w - tongue_w) / 2` with `direction: "reverse"` centers the angled tongue across `Y ∈ [17, 83]` (`width = 66 mm`).
