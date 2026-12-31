# NEON DRIVE: TOKYO — AURELIA Drive

A standalone Windows x64 driving prototype built in Godot 4.8. The original
AURELIA Blender model is embedded in the game. This project ports the separate
Unity customization prototype's core controls to Godot.

## Play

Run NEON-DRIVE-AURELIA-v070.exe. W / Up accelerates, S / Down brakes and reverses,
A / Left steers left, D / Right steers right. Space applies the handbrake,
Shift boosts, C cycles cameras, F toggles headlights, Q / E signals, and R
toggles rain. Tab opens the garage and settings. Escape also opens the menu.
T starts or ends the eight-checkpoint time attack. Backspace recovers the
vehicle; recovery during a run adds five seconds. The minimap shows the
nearby streets and the next checkpoint. The menu pauses driving and the timer.

The garage changes paint, metallic response, roughness, glass tint, wheel
styles, spoiler, aero kit, ride height and performance stages. Changes are
saved in the Godot user data folder. Settings include day, sunset and night,
rain, four graphics presets and master volume. Six named factory presets share
the same vehicle architecture. The fastest completed time is saved locally.

## Source and build

Open project.godot in Godot 4.8 Standard. Install the matching export templates
using Editor > Manage Export Templates, then export the Windows Desktop
preset. The preset embeds the game data in one executable.

From the command line, after installing the templates

    godot --headless --editor --path . --import --quit
    godot --headless --editor --path . --export-release "Windows Desktop" NEON-DRIVE-AURELIA.exe

The project also supports a headless smoke test

    godot --headless --path . -- --smoke-test

## Scope

The city, traffic and driving physics are procedural. The road and facade
shaders use Godot's Forward+ renderer. If Vulkan is unavailable, try running
the executable with --rendering-method gl_compatibility. Some reflections
and effects are reduced in that mode.

This is a playable prototype, with a simplified planar vehicle model. The
separate Blender photographic renders and Unity project are in the unified
showcase release. Their rendering and physics are not identical to this
Godot port. The city is finite and does not include story missions or
multiplayer.

Version 0.7.0 adds a city landmark, overhead road signs, roof and street
details, an updated road shader, contact shading, a minimap and time attack.
The planar bicycle model limits steering by available grip. It remains a
prototype model without full suspension or per-wheel rigid-body simulation.
The city is procedurally generated and is not a photogrammetric Tokyo map.
The six factory presets share one 3D chassis. Story missions, online play and
additional chassis remain future work.

See IMPROVEMENT_MASTER_PROMPT.md for the detailed development brief and
CHANGELOG.md for the release changes. Build outputs are Windows x64 only.

Godot and third-party notices are in licenses/ and can also be viewed from
Settings > Engine licenses.
