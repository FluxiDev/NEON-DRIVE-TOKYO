# Build and release

## Local release build

On Windows with the .NET 8 SDK installed:

```powershell
dotnet restore .\NEON-DRIVE-TOKYO.csproj
dotnet publish .\NEON-DRIVE-TOKYO.csproj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -o .\artifacts\publish
Compress-Archive -Path .\artifacts\publish\* -DestinationPath .\artifacts\NEON-DRIVE-TOKYO-win-x64.zip -Force
```

Run the published executable on a clean Windows x64 machine before publishing. A self-contained build includes the .NET runtime and may be significantly larger than a framework-dependent build.

## GitHub Actions release

Push a version tag such as `v0.1.0`. The `windows-build.yml` workflow builds the app and attaches the real ZIP output to a GitHub Release. Do not manually copy a placeholder file or label an unrun build as a release.

## Website connection

The companion website reads the latest release from the GitHub Releases API and enables its download link only when that release contains `NEON-DRIVE-TOKYO-win-x64.zip`. Until then it shows Coming Soon.
