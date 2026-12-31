# NEON DRIVE: TOKYO • AURELIA Coast 0.10.0

A Windows x64 driving prototype in Godot 4.8. The game opens on Ocean Boulevard. The player can drive the AURELIA through Coral Bay, preview seven finishes, and run a short in-engine pursuit sequence.

## Play

Launch `NeonDriveTokyo-Coast-0.10.0.exe` directly or extract it from the Windows ZIP first. The unsigned executable embeds the game data. No Godot editor or separate PCK is needed. The tested renderer was Vulkan Forward+ on Windows and a GeForce RTX 4070 SUPER.

| Key | Action |
| --- | --- |
| W / S | Accelerate, brake and reverse |
| A / D | Steer left and right |
| Space | Handbrake |
| C / F | Cycle cameras or toggle headlights |
| Q / E | Toggle left and right indicators |
| R | Reset position and front bumper |
| G | Open the garage with live orbit view |
| H | Hide or show instruments |
| Esc | Open or close the menu, exit the film |
| F9 | Start or cancel the 18.5-second pursuit |

The Hungarian **Beállítások** panel controls quality, time of day, fullscreen and wet or dry road appearance. High and Ultra use a second camera for planar reflections on Forward+. Ultra adds screen-space reflections. Low and Medium use reduced render scale. Preferences use the same Godot user data folder as 0.9.0. Select **Naplemente** and **Eső után** for sunset after rain.

## Graphics changes

- The original AURELIA GLB supplies the body and cockpit. The runtime separates painted wheel arches from spinning rims, adds a rear badge, plate, contact shadow, brake lighting, a metallic clearcoat shader and tinted glass.
- The city now contains a waterfront, sails, palm crowns with modeled leaflets, shop signs, lamp posts, benches, balconies and illuminated towers. A procedural sky and sunlight share the same sun direction.
- The road uses a continuous puddle mask, surface grain, worn markings, damp tire trails and spray. The city has 23 moving vehicles with eight civilian body styles and a patrol variant.
- The HUD shows traffic, location, speed and simulated RPM. Garage and display settings are saved locally.
- The F9 scene temporarily takes camera control. It stages a pursuit with a helicopter, contact effects, a slow-motion jump and landing, then restores the previous drive. The timing, collision and flight path are choreographed. It is separate from the Blender film and does not provide free-roam pursuit AI or soft-body crash physics.

## Build and test

Install Godot 4.8 stable and matching Windows export templates. Open `game/project.godot` or run the following from the AureliaDriveWindows directory with the Godot console executable on PATH. The test changes preferences so it runs with a separate user data directory.

```powershell
godot --headless --editor --path game --import --quit
$prior = $env:APPDATA
try {
    $env:APPDATA = Join-Path $PWD '.testdata'
    New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
    godot --headless --path game --script res://smoke_test.gd
    if ($LASTEXITCODE -ne 0) { throw 'Scene verification failed' }
} finally {
    $env:APPDATA = $prior
}
godot --headless --path game --export-release "Windows x64" ../NeonDriveTokyo-Coast-0.10.0.exe
```

The embedded GLB contains the source texture. On first import Godot extracts it beside the model. The optional Blender script is included for regenerating the GLB with the 0.8.0 master scene open. The game includes Godot and third-party notices under the menu's credits.

## Release maintenance

Use a `coast-v*` tag on this branch and a versioned Coast filename. The repository's earlier `v*` workflow publishes a separate .NET build. Confirm the GitHub asset digest against the local executable and the EXE inside the ZIP before distributing a release.

