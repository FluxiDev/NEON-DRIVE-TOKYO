# Development status

Last updated: 2026-12-16

## First 3D prototype status

| Area | Status |
| --- | --- |
| Native Windows desktop app | .NET 8 WPF application |
| Perspective 3D scene | Procedural geometry, original car meshes, city blocks and skyline |
| Driving | Keyboard steering, acceleration, reverse, brake, handbrake and nitro |
| Traffic | Small set of moving vehicles on the avenue |
| Garage | Four fictional cars and five power-tune levels |
| Graphics | Low / Medium / High / Ultra / Custom; custom detail slider |
| Display | Window size, fullscreen and 30 / 60 / 120 FPS timer cap |
| Environment | Daylight by default; sunset / night, clear / rain and wet-road grip |
| Camera and lights | Chase / bonnet view and toggleable headlights |
| Settings and save data | Local JSON stores graphics, car choice, credits and tune level |
| Unreal Engine 5 / Nanite / Lumen | Not implemented; this environment has no Unreal Engine installation |
| High-detail vehicle assets | Not implemented; vehicles use original procedural prototype geometry |
| Characters, story and licensed cars | Not implemented |
| Audio, controller, pedestrians and multiplayer | Not implemented |
| Linux | Not implemented |

## Technical direction

A real WPF `Viewport3D` renders perspective 3D meshes in a native Windows application. The scene and vehicles are generated from original geometry at runtime. Graphics profiles vary city building count, facade detail, signs, street props and rain density. Settings are persisted under `%LOCALAPPDATA%\NeonDriveTokyo\settings.json`.

This is an executable 3D prototype, not an Unreal project or a representation of AAA production quality. The next major milestone for a full open world is migration to a dedicated game engine and authored 3D assets.

## v0.2.1 daylight pass

- Set daytime as the first-run default and migrate older unversioned settings to day once.
- Added warm sun illumination, a layered blue-to-horizon sky, brighter road and pavement colors, daylight architecture and reflective window materials.
- Turned off emissive neon in daytime while keeping night and sunset palettes selectable.
- This remains WPF's built-in 3D lighting/material pipeline; there is no custom PBR/HLSL shader or shadow map system.
# v0.2.1 daylight pass

- Set daytime as the first-run default and migrate older unversioned settings to day once.
- Added warm sun illumination, a layered blue-to-horizon sky, brighter road and pavement colors, daylight architecture and reflective window materials.
- Turned off emissive neon in daytime while keeping night and sunset palettes selectable.
- This remains WPF's built-in 3D lighting/material pipeline; there is no custom PBR/HLSL shader or shadow map system.

