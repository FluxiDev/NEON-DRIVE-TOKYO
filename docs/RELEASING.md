# Build and release

## Local Windows build

On Windows with the .NET 8 SDK installed:

~~~powershell
dotnet restore .\NEON-DRIVE-TOKYO.csproj
dotnet publish .\NEON-DRIVE-TOKYO.csproj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -o .\artifacts\publish
Compress-Archive -Path .\artifacts\publish\* -DestinationPath .\artifacts\NEON-DRIVE-TOKYO-win-x64.zip -Force
~~~

The ZIP includes the runtime and launches `NeonDriveTokyo.exe` on Windows x64.

## GitHub Actions release

Push a version tag such as `v0.3.0`. The `windows-build.yml` workflow builds the app, stores the ZIP as a workflow artifact, and attaches both the ZIP and standalone `NeonDriveTokyo.exe` to the corresponding GitHub Release. Publish only after a Windows build completes successfully.

## Website connection

The companion website reads the latest GitHub Release and enables download when the release includes `NEON-DRIVE-TOKYO-win-x64.zip`.

