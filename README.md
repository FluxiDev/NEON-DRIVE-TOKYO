# NEON DRIVE: TOKYO

**First playable · Windows PC · version 0.1.0**

A small, native Windows driving game built as a real, buildable first step toward the larger NEON DRIVE: TOKYO project. It uses C# and Windows Forms with a custom 2D renderer; it is not an Unreal Engine project and it does not claim to be the requested AAA 3D game.

## Play

1. Install the **.NET 8 Desktop Runtime** for Windows x64, or use the self-contained ZIP attached to a GitHub Release when one exists.
2. Download `NEON-DRIVE-TOKYO-win-x64.zip` from the Releases page.
3. Extract the ZIP and run `NeonDriveTokyo.exe`.

This workspace also contains the tested, self-contained local package at `artifacts/NEON-DRIVE-TOKYO-win-x64.zip`. It is not a GitHub Release download yet.

For source builds, install the .NET 8 SDK and run:

```powershell
dotnet run --project .\NEON-DRIVE-TOKYO.csproj
```

## Controls

| Input | Action |
| --- | --- |
| W / Up | Accelerate |
| S / Down | Brake / reverse |
| A / D or Left / Right | Steer |
| Space | Handbrake / initiate a drift |
| Shift | Nitro |
| Enter | Start a four checkpoint route |
| R | Toggle rain |
| F2 | Cycle Low, Medium, High, Ultra visual density |
| M | Switch automatic/manual transmission |
| Q / E | Shift down/up in manual mode |
| Escape | Pause / resume |
| G (menu) | Open garage |
| A / D (garage) | Choose an original car |
| U (garage) | Buy a power tune for 900 CR |

## What's playable now

- A free-roam night district drawn by the game itself, with procedural blocks, road grids, lane markings, neon edges, street labels and lightweight traffic.
- A keyboard-driven car with acceleration, braking, reverse, steering, lateral grip, handbrake, wet-road grip changes, nitro, gears and RPM display.
- Three original fictional cars, a garage, five purchasable engine tune levels, four visual-density presets, rain toggle, route checkpoints, drift rewards and a local save file.
- HUD with speed, revs, gear, minimap, credits, route state and drift points.
- A native 1440 × 900 resizable game window. Keyboard controls work throughout; mouse selection works in the main menu.

The driving model is deliberately a compact arcade-simulation prototype. It is not wheel-level tire physics. The current build has no licensed vehicles, 3D assets, pedestrians, story, online play, Linux build, controller mapping, audio, day/night simulation, snow, damage or full city streaming. These are future work, not implemented features.

## Save data

The game stores credits, selected car, tune level, visual preset, best drift and best route time under:

```text
%LOCALAPPDATA%\NeonDriveTokyo\save.json
```

## Build and smoke check

```powershell
dotnet build .\NEON-DRIVE-TOKYO.csproj -c Release
.\scripts\smoke-test.ps1
```

The smoke check validates road geometry and the renderer, then captures a PNG through the same game renderer. The repository workflow builds on Windows and attaches a zipped publish output to version tags. A downloadable release is not advertised until a real release asset exists.

## Project layout

```text
NEON-DRIVE-TOKYO.csproj    Windows desktop application
Program.cs                Application entry point and capture mode
GameForm.cs               Renderer, input, driving loop, garage and save system
docs/                     Development status and release steps
.github/workflows/        Windows build and release automation
```

## Roadmap

1. First playable: driving, camera, HUD and one original night district.
2. Improve collision, vehicle handling, traffic behavior, input options and audio.
3. Add a content pipeline and migrate to a supported 3D engine for real 3D assets and a larger streamed world.
4. Add character, story and race content after the driving foundation.
5. Add online play only with a real server implementation and testing.

See [development status](docs/DEVELOPMENT.md) and [release guide](docs/RELEASING.md).

## License

Source code is MIT licensed. The game uses original placeholder vehicle names and code-drawn art. No car-maker marks, third-party screenshots, music or models are included.
