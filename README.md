# NEON DRIVE: TOKYO

**First playable 3D prototype · Windows x64 · v0.3.0**

NEON DRIVE: TOKYO is a native Windows desktop driving prototype built with .NET 8 and WPF 3D. Its four original anime-inspired sports car variants use shared, detailed GLB vehicle models, textured materials and animated wheels. The city remains a procedural Tokyo-inspired driving district.

## Download and play

1. Open the [latest GitHub Release](https://github.com/FluxiDev/NEON-DRIVE-TOKYO/releases/latest).
2. Download `NEON-DRIVE-TOKYO-win-x64.zip` and extract it, or download `NeonDriveTokyo.exe` directly.
3. Run `NeonDriveTokyo.exe`.

Both release downloads are self-contained and include the .NET runtime and the embedded car models. They are for Windows x64.

## Playable features

- A perspective 3D Tokyo-inspired avenue with a bright daylight sky, warm directional sun, reflective windows, city buildings, lane markings, street lights, distant skyline and moving traffic.
- Four detailed, original car variants: Red Meteor, Yellow Lightning, Stealth Shadow and White Blizzard. All share one chassis and handling profile, with their own paint, carbon-fiber details and brake colors.
- GLB bodywork and interior geometry with imported PBR base-color textures; approximated metallic, roughness and emissive response in WPF 3D.
- Animated wheel rotation, steering angle and brake assemblies in the driven vehicle model.
- Garage selection for all four cars and five power-tune levels that change acceleration and top speed.
- Keyboard driving, handbrake drifting, nitro, chase and bonnet cameras, working headlights and a speed / gear / RPM display.
- Clear or rainy weather; wet-road grip changes while rain streaks are visible.
- Daytime lighting is the new default; sunset and night remain selectable in settings.
- Graphics settings for Low, Medium, High, Ultra or Custom world detail, window resolution, frame-rate cap, fullscreen and camera.
- Settings, selected car, credits and tune level saved locally.

## Controls

| Input | Action |
| --- | --- |
| W / Up | Accelerate |
| S / Down | Brake / reverse |
| A / D or Left / Right | Steer |
| Space | Handbrake / drift |
| Shift | Nitro |
| C | Switch chase / bonnet camera |
| F | Toggle headlights |
| Enter | Start from the title screen |
| Escape | Pause / resume or leave a menu |
| Left / Right in Garage | Select car |

## Settings and saves

Open **Settings / Graphics** from the title screen or pause menu. The Custom preset uses the world-detail slider. Settings are written to `%LOCALAPPDATA%\NeonDriveTokyo\settings.json`.

## Build from source

Install the .NET 8 SDK on Windows, then run:

~~~powershell
dotnet restore .\NEON-DRIVE-TOKYO.csproj
dotnet publish .\NEON-DRIVE-TOKYO.csproj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -o .\artifacts\publish
Compress-Archive -Path .\artifacts\publish\* -DestinationPath .\artifacts\NEON-DRIVE-TOKYO-win-x64.zip -Force
~~~

The GitHub Actions workflow builds the Windows ZIP for `v*` tags and attaches it to the matching Release.

## Current scope

This is an early 3D driving slice, not the planned AAA open-world game. The city is one compact procedural district. It does not yet include Unreal Engine, Nanite/Lumen, high-detail licensed vehicles, pedestrians, anime characters, story missions, audio, multiplayer, Linux support or a streamed Japan-sized map. Those features are not represented as working in this build.

The daylight look uses WPF 3D directional lighting, specular materials and a procedural sky/sun. It does not use a custom PBR or HLSL shader pipeline.

## Project layout

~~~text
NEON-DRIVE-TOKYO.csproj   Windows WPF 3D application
Program.cs                Application entry point
MainWindow.cs             Menus, driving, settings and HUD
Scene3D.cs                Procedural 3D city, traffic and imported drivable cars
Assets/Cars/*.glb         Four embedded car variants used in-game
GltfCarAsset.cs           Runtime GLB mesh, material, texture and wheel loader
GameCars.cs               Shared car catalog for garage and driving setup
GameSettings.cs           Saved settings and graphics presets
docs/                     Development status and release instructions
.github/workflows/        Windows build and release automation
~~~

## Optional 3D vehicle asset collection

The repository also includes an editable Blender project and four original JDM-style coupe variants. The collection contains GLB and FBX exports, four-view renders, presentation sheets, generated carbon PBR maps and regeneration instructions.

- [Open the vehicle collection and README](assets/ANIME-JDM-COLLECTION/README.md)
- [View the Red Meteor four-view presentation](assets/ANIME-JDM-COLLECTION/sheets/RED_METEOR__FOUR_VIEW.png)
- [Browse all collection files](assets/ANIME-JDM-COLLECTION/)

These are procedural concept assets for further development, not finished driving-game rigs or production CAD.

## License

Source code is MIT licensed. Vehicle names, geometry, interface and procedural graphics are original fictional content.

