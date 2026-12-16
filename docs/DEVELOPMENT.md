# Development status

Last updated: 2026-12-16

## Phase 1 prototype status

| Area | Status |
| --- | --- |
| Native Windows desktop app | Implemented with .NET 8 WinForms |
| One playable Tokyo-inspired district | Implemented as a procedurally drawn 2D night map |
| Driving and chase camera | Implemented with a compact arcade-simulation model |
| Speedometer, tachometer, gear, minimap | Implemented |
| Rain and visual-density settings | Implemented as rendering and grip modifiers |
| Garage and original car selection | Implemented, three fictional cars |
| Power tuning | Five credit-funded levels; changes acceleration and top speed |
| Local progression save | Implemented |
| Four-checkpoint time route and drift rewards | Implemented |
| 3D Unreal/Chaos/Nanite/Lumen | Not implemented; Unreal was not installed in the build environment |
| 30 licensed or 3D cars | Not implemented |
| Anime characters and story | Not implemented |
| Audio, controller, pedestrians, Linux | Not implemented |
| Multiplayer / car meets | Not implemented |
| Public download release | Pending a tested distributable build and GitHub release |

## Technical direction

This vertical slice chooses a native Windows desktop app so driving can be played without a browser. The current renderer is 2D GDI+ and all objects are original procedural placeholder art. If the project grows toward the requested large 3D world, the next engineering milestone is a real 3D engine/content pipeline, not relabeling this prototype as UE5.
