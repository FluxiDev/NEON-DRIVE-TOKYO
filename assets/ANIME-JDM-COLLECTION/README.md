# Anime JDM Sports Car Collection

Four original, unbranded sports-coupe variants modeled from the supplied visual direction:

- **RED METEOR** — racing red
- **YELLOW LIGHTNING** — lemon yellow
- **STEALTH SHADOW** — satin black
- **WHITE BLIZZARD** — pearl white

All variants share one procedural chassis and part layout. The generator assigns variant paint, caliper and trim materials while preserving matching geometry and dimensions.

## Deliverables

- `ANIME_JDM_MASTER_PROJECT.blend` — organized master scene, with studio cameras, lighting and four editable vehicle collections.
- `exports/*.glb` — four glTF binary models with PBR materials and textures.
- `exports/*.fbx` — four FBX models for common DCC and game-engine workflows.
- `renders/` — four individual camera views per vehicle (hero, side, front and rear).
- `sheets/` — four-view presentation sheets for each vehicle.
- `textures/` — generated carbon-twill albedo and normal maps.
- `MODEL_AUDIT.json` — generated geometry counts, dimensions and render/export inventory.
- `VALIDATION_REPORT.json` — Blender re-import checks for all eight GLB/FBX exports.
- `tools/generate_models.py` — source generator.
- `tools/validate_assets.py` — export re-import validation helper.

## Open the Blender project

1. Install Blender **5.2.x** or newer.
2. Open `ANIME_JDM_MASTER_PROJECT.blend`.
3. The Red Meteor is visible by default. In the Outliner, toggle the other `VEHICLE_*` collections to inspect their matching variants.
4. Use the `PRESENTATION_CAMERAS` collection for the four prepared views. Render with F12.

## Regenerate the collection

From the repository folder, run:

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe' -b --python tools\generate_models.py
```

The script recreates the GLB and FBX exports, renders, presentation sheets, audit JSON and master `.blend` file under this folder. Blender's command-line render uses Eevee.

To re-import and check all exports in Blender:

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe' -b --python tools\validate_assets.py
```

## Shared dimensions

- Overall body length: approximately **4.79 m**
- Overall width: **2.27 m**
- Maximum height (includes the rear wing): **1.57 m**
- Wheelbase: **2.54 m**
- Track width: **1.50 m**

Each generated vehicle collection contains 323 objects, including separated bodywork, aerodynamics, lighting, wheels, brakes, interior and glass groups. The audit file records the measured mesh counts and bounds for each variant.

## Scope and known limitations

These are procedural, editable concept assets intended for visualization and further game development. They are original and unbranded; they do not copy vehicle badges or claim manufacturer licensing. The models include detailed visible geometry and PBR materials, but they are **not hand-sculpted CAD or production topology**, and they have not been validated as drivable game vehicles. Suspension rigs, collision setup, LODs, animation, and engine-specific material conversion remain future integration work. The supplied reference sheets are design guides, not screenshots of a playable game.

## Folder layout

```text
ANIME-JDM-COLLECTION/
├── ANIME_JDM_MASTER_PROJECT.blend
├── MODEL_AUDIT.json
├── tools/generate_models.py
├── exports/     # 4 GLB + 4 FBX
├── renders/     # 16 PNG views
├── sheets/      # 4 PNG presentation sheets
└── textures/    # packed/generated PBR maps
```
