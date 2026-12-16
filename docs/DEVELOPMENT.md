# Development status

Last updated: 2026-12-16

## First 3D prototype status

| Area | Status |
| --- | --- |
| Native Windows desktop app | .NET 8 WPF application |
| Perspective 3D scene | Procedural city blocks, skyline and traffic; imported GLB player car |
| Driving | Keyboard steering, acceleration, reverse, brake, handbrake and nitro |
| Traffic | Small set of moving vehicles on the avenue |
| Garage | Red Meteor, Yellow Lightning, Stealth Shadow and White Blizzard; five power-tune levels |
| Graphics | Low / Medium / High / Ultra / Custom; custom detail slider |
| Display | Window size, fullscreen and 30 / 60 / 120 FPS timer cap |
| Environment | Daylight by default; sunset / night, clear / rain and wet-road grip |
| Camera and lights | Chase / bonnet view and toggleable headlights |
| Settings and save data | Local JSON stores graphics, car choice, credits and tune level |
| Unreal Engine 5 / Nanite / Lumen | Not implemented; this environment has no Unreal Engine installation |
| High-detail vehicle assets | Four shared-chassis GLB variants embedded in the app, with imported base-color textures and metallic/roughness approximations |
| Vehicle animation | Wheel spin and front-wheel steering are driven from the current vehicle speed and steering input |
| Characters, story and licensed cars | Not implemented |
| Audio, controller, pedestrians and multiplayer | Not implemented |
| Linux | Not implemented |

## Technical direction

A real WPF `Viewport3D` renders perspective 3D meshes in a native Windows application. City and traffic geometry are generated at runtime; the selected car is loaded from an embedded GLB asset with its node transforms, triangle meshes, UVs, colors and bundled albedo textures. Wheel subassemblies are separated so the game can spin the wheels, steer the front axle and keep brake calipers fixed to the knuckles. Graphics profiles vary city building count, facade detail, signs, street props and rain density. Settings are persisted under `%LOCALAPPDATA%\NeonDriveTokyo\settings.json`.

This is an executable 3D prototype, not an Unreal project or a representation of AAA production quality. The next major milestone for a full open world is migration to a dedicated game engine and authored 3D assets.

## v0.3.0 drivable car collection

- Replaced the four geometric player-car placeholders with the four detailed shared-chassis GLB variants.
- Embedded car models and their texture maps into the Windows application so the standalone build does not need a separate asset folder.
- Added GLB material loading for base-color images, UV transforms, metallic/roughness highlights and emissive lights.
- Separated each wheel assembly; tire, rim and rotor rotate, the front wheels steer, and brake calipers remain stationary relative to the steering knuckle.
- Kept a shared 410 HP base setup for every visual variant; garage power tune still changes acceleration and top speed.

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

