# NEON DRIVE: TOKYO • AURELIA Coast 0.10.0

This branch contains the playable Windows x64 graphics update. The current Godot project is under [AureliaDriveWindows](AureliaDriveWindows/README.md). Open [game/project.godot](AureliaDriveWindows/game/project.godot) in Godot 4.8 or download **NeonDriveTokyo-Coast-0.10.0.exe** from [Releases](https://github.com/FluxiDev/NEON-DRIVE-TOKYO/releases). Press G for the live garage, F9 for the pursuit sequence and Esc for settings.

The earlier WPF project remains at the repository root for reference. Its original instructions follow.

---

# NEON DRIVE: TOKYO — Windows v0.5.0

A native Windows x64 WPF 3D driving prototype. The self-contained
NeonDriveTokyo.exe includes the .NET runtime and embedded vehicle models.

## Play

Run NeonDriveTokyo.exe on 64-bit Windows. In the garage, select AURELIA /
Titanium Teal to drive the new showcase model. The six previous variants
remain available.

## Controls

- W / Up: accelerate
- S / Down: reverse or slow down
- A / Left: steer left
- D / Right: steer right
- Space: handbrake drift
- Shift: nitro
- C: camera
- F: headlights
- Escape: pause

Graphics presets, time of day, rain, camera and resolution are in Settings.

## Build

Install the .NET 8 SDK on Windows, then run

    dotnet publish NEON-DRIVE-TOKYO.csproj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=true

The output is under bin/Release/net8.0-windows/win-x64/publish/.

Run the embedded-model check with

    NeonDriveTokyo.exe --self-test C:\path\to\report.txt

The report contains model bounds and the exit code is nonzero on failure.

## Scope

This is a WPF driving prototype. Materials and lighting are approximated by
WPF 3D. The separate Blender photographic renders and Unity source project
are available in the unified showcase release; this executable does not run
Blender or Unity and does not reproduce their rendering pipeline. Unity
customization code is not part of this executable.
