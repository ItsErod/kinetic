# Releasing KINETIC

Every milestone gets an annotated tag and a GitHub Release with a Windows zip.

## Which build goes where

- v0.1.x: the frozen Rust + Bevy build. The Release workflow (.github/workflows/release.yml) builds and publishes its zip only for v0.1.x tags.
- v0.2.0 and later: the Godot 4 game in godot/. The Release workflow does not package anything for these tags. The zip comes from the PC Auto Build.

## Godot release steps (PC)

Auto Build copies each build to Desktop\KINETIC Builds\KINETIC v<version>\ with KINETIC.exe (game data packed inside) and version.txt. version.txt has the exact commit on its Commit: line.

The quick way, from the repo folder on the PC:

    powershell -NoProfile -ExecutionPolicy Bypass -File tools\release-godot.ps1 -Tag v0.2.0-preview.2 -Build 0.2.0-dev.600 -Prerelease

The script does the steps below. To do them by hand:

1. Pick the Auto Build, for example Desktop\KINETIC Builds\KINETIC v0.2.0-dev.600, and read the commit from its version.txt.
2. Create an annotated tag on that exact commit and push it (never force-push):

       git fetch origin
       git tag -a v0.2.0-preview.2 <commit> -m "KINETIC v0.2.0 preview 2 (0.2.0-dev.600)"
       git push origin v0.2.0-preview.2

3. Zip KINETIC.exe and version.txt as KINETIC-<tag>-windows.zip.
4. Create the release with the zip attached. Add --prerelease for previews and release candidates:

       gh release create v0.2.0-preview.2 KINETIC-v0.2.0-preview.2-windows.zip --verify-tag --prerelease --title "KINETIC v0.2.0 preview 2" --notes-file notes.md

## Notes

- Release notes stay short and plain: what the build is, the commit, and how to run it. No em dashes.
- Release zips are build artifacts. Packed third-party assets inside KINETIC.exe are fine, but never put loose third-party source files (.glb, .blend, source folders) in a zip or in the repo.
- Debug exports should say so in the notes.
