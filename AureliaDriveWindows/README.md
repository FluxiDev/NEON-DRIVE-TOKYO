# AURELIA Drive — Windows v0.9.0

A playable Godot 4.8 Windows x64 driving prototype using the AURELIA cinematic vehicle. The executable contains the game data and does not require Godot or .NET to run.

## Play

Run NeonDriveTokyo.exe on Windows 10/11 with a Vulkan-capable graphics driver. If Vulkan is unavailable, try launching from a terminal with `NeonDriveTokyo.exe --rendering-method gl_compatibility`. Some visual effects are reduced in compatibility mode.

- W / Up — accelerate
- S / Down — brake and reverse
- A / Left — steer left
- D / Right — steer right
- Space — handbrake
- C — camera
- F — lights
- Q / E — turn indicators
- R — reset position
- G — garage
- Esc — pause / close menu

Settings include four graphics presets, time of day and fullscreen. Garage settings include paint, performance tuning and ride height. Preferences are saved in Godot's user data folder.

## Source and build

Install Godot 4.8 stable and its matching export templates. Open game/project.godot. For a release, run from this directory with the Godot console executable on PATH:

```powershell
godot --headless --editor --path game --import --quit
godot --headless --path game --export-release "Windows x64" NeonDriveTokyo.exe
godot --headless --path game --script res://smoke_test.gd
```

The Windows preset embeds the PCK in the executable. The included GLB is the exported vehicle. The optional export_car.py is for Blender 5.2 and expects the AURELIA cinematic master .blend to be opened first. It writes aurelia.glb beside the script.

## Scope

This is a compact procedural city driving prototype. The cinematic scene is a separate Blender project. The playable version uses simplified traffic, approximate vehicle dynamics and real-time graphics, and has no multiplayer or story campaign. The executable is unsigned.

Godot and third-party notices are available under Credits in the game and in game/licenses/GODOT_NOTICE.txt.
