# macOS builds (pipeline)

Owner: KINETIC Pipeline bot. Added Dec 14, 2026 at Ethan's request (via the KINETIC lead).

## What happens on every build

1. **Windows first, unchanged.** `hub-logs\builds\autobuild.ps1` (task KINETIC Auto Build) exports the Windows debug EXE to
   `Desktop\KINETIC Builds\KINETIC v<version>` exactly as before. It publishes only after the C24 replay gate passes (see checks.md), so a Mac build only ever follows a passing Windows replay. Right after it publishes, it only kicks the task
   **KINETIC Mac Build** (one `Start-ScheduledTask` call inside try/catch). Nothing Mac related can fail or slow the Windows build.
2. **Mac export, separate.** `hub-logs\builds\macbuild.ps1` (task KINETIC Mac Build, every 3 minutes plus the kick, hidden via
   hidden.vbs, below normal priority) picks the newest Windows build, reads its Version and Commit from version.txt and exports
   the same commit with the same version name (for example v0.2.0-dev.594):
   - own clone `C:\Users\ethan\kinetic-build-mac` (fetched from the Windows build clone, no network, no credentials),
   - own mutex `Global\KineticMacBuild`, own log `hub-logs\builds\mac\mac.log`, own `mac\status.json`,
   - writes its own `export_presets.cfg` (preset "macOS", universal arm64 + x86_64, bundle id dev.erod.kinetic) in that clone only,
   - `Godot_v4.8-stable_win64_console.exe --headless --export-debug "macOS" KINETIC-<tag>-macos.zip` (debug, same as Windows),
   - signing: Godot's built-in ad-hoc signer (`codesign/codesign=1`). No Apple Developer ID, no money spent.
   - checks: exit code, zip over 30 MB, zip has `KINETIC.app/Contents/MacOS/` and `_CodeSignature/CodeResources`.
   - output `hub-logs\builds\mac\KINETIC-v<version>-macos.zip`, newest 3 kept, the same as Windows (pruned by build-housekeeping.ps1, see Retention).
   - If it falls behind it skips to the newest Windows build. A failed version is not retried (next build tries again).
   - Skips while gaming.flag, builds-pause.flag or **mac-build-pause.flag** exists in kinetic-refs, and waits when free RAM is
     under the presence RAM floor plus 4 GB (presence-lib.ps1).
   - First build: about 5 minutes (import about 1 minute from the seeded cache, export about 4 minutes).
3. **Template.** The macOS export template (`%APPDATA%\Godot\export_templates\4.8.stable\macos.zip`) was installed from the
   official free Godot 4.8 templates by `hub-logs\builds\install-mac-template.ps1` (sha512 checked). macbuild.ps1 reruns it if the file
   ever goes missing.
4. **ETC2/ASTC.** Not needed: the universal export works with the existing S3TC/BPTC import. If a future Godot refuses, create
   `kinetic-refs\mac-astc.flag` and the Mac clone turns on import_etc2_astc (Mac clone only, first import is slow).

## Verified (Dec 14, 2026, first Mac build v0.2.0-dev.594, on the M1, never launched)

- `codesign -dv`: Format=app bundle with Mach-O universal (x86_64 arm64), Signature=adhoc, Identifier=dev.erod.kinetic.
- `codesign --verify --deep --strict`: valid on disk, satisfies its Designated Requirement.
- `spctl -a`: rejected, as expected for ad-hoc (not notarized). First open: right click KINETIC.app, Open. Builds copied with
  curl or ditto have no quarantine flag; the M5 copy clears it anyway.
- Re-signing on the M1 (`codesign --force --deep -s -`) is not needed. If it ever is, pull the zip from the tailnet site on the M1,
  `ditto -x -k`, sign, `ditto -c -k --keepParent KINETIC.app`.

## Downloads on the builds site

The tailnet site (https://desktop-6mubulu.tailce0fe0.ts.net, the Tailscale-only face of bots.erod.dev) is served by
`kinetic-refs\pipeline\bots-proxy.py` (task KINETIC Bots Proxy). GET only, read only:

- `/builds` gets a DOWNLOADS table (Version, Windows EXE, macOS zip) injected above "BUILDS ON THE PC".
- `/dl/win/<tag>`: the EXE from `Desktop\KINETIC Builds\KINETIC <tag>` (newest 3, pruned by build-housekeeping.ps1).
- `/dl/mac/<tag>` and `/dl/mac/latest`: the Mac zip from `hub-logs\builds\mac`.
- `/dl/index.json`: builds, mac_latest, mac_status, desk_copy_enabled.
- Files stream from disk in 1 MB chunks (no big RAM use). The Cloudflare worker at bots.erod.dev is unchanged and has no file links. bots.erod.dev is intentionally only a private notice since Dec 13; the tailnet /builds page is the real builds site.

## M5 Desktop copy (DISABLED)

Ethan stopped all M5 work on Dec 14, 2026 at 10:05 AM ET. The copy step exists but is off and **not installed on the M5**:

- Script: `kinetic-refs\pipeline\mac\m5-desk-copy.sh`, launchd plist `dev.erod.kinetic-m5-deskcopy.plist` (every 10 minutes, Background, Nice 10).
- It pulls `mac_latest` from the tailnet site with `taskpolicy -b nice`, unzips with ditto into
  `~/Desktop/KINETIC Builds/KINETIC <tag>/KINETIC.app` (plus version.txt, same as the Windows folder), runs
  `xattr -dr com.apple.quarantine`, keeps the newest 3 and never launches anything.
- It does nothing unless ALL hold: `hub-logs\builds\mac-desk-copy.enabled` exists on the PC, no
  `~/kinetic-m5-worker/STOPPED-BY-ETHAN` on the M5, no `~/m5-away.flag` on the M5. Clear the M1 m5-away.flag by hand first.
- To turn on (only after Ethan says so): copy the script to `~/kinetic-m5-deskcopy/` on the M5, the plist to
  `~/Library/LaunchAgents/`, `launchctl bootstrap gui/$(id -u)` it, then create the PC flag.

## GitHub milestone releases

Cadence (Ethan, Dec 14 2026): one v0.2.0-preview release a week (v0.2.0-preview.2, .3 and so on), each with a Windows zip and a macOS zip.

`tools/release-godot.ps1` attaches `KINETIC-<tag>-macos.zip` next to the Windows zip. It refuses to tag when the Mac zip for that
Auto Build is missing, unless `-NoMac` is passed. Merged into godot-port on Dec 14, 2026. Only the newest 3 Mac zips are kept, so release a recent build or protect it first (see Retention).

## Retention (newest 3, Dec 14 2026)

- Rule (Ethan, Dec 14 2026): keep only the 3 most recent Mac zips, the same as the Windows builds. Local files only: no GitHub
  release assets, tags or releases are ever deleted.
- Where the prune lives: `kinetic-refs\pipeline\build-housekeeping.ps1` (task KINETIC Build Housekeeping, every minute, hidden).
  Step 3 prunes `hub-logs\builds\mac\KINETIC-v*-macos.zip` to the newest 3 by LastWriteTime (build time), skips zips under
  2 minutes old and logs each deletion to `pipeline\build-housekeeping.log`. The same script keeps the newest 3 Windows build
  folders in `Desktop\KINETIC Builds`.
- Backstops: macbuild.ps1 (`$Keep = 3`) prunes after each Mac publish, and autobuild.ps1 prunes Mac zips to 3 right after its
  Windows keep step (autobuild itself caps Windows folders at 15; housekeeping brings them down to 3).
- hubdemo1 exclusion: anything with `hubdemo1` in its name is never pruned, in all three scripts, Windows folders included.
  To protect a release cut, copy its zip to a name containing hubdemo1 (for example `KINETIC-v0.2.0-dev.hubdemo1-macos.zip`).
- `kinetic-refs\mac-build-pause.flag`: while it exists no new Mac exports run, so no newer zips land and push a frozen build
  out of the newest 3. Delete it to resume. It does not stop the prune itself.
- Backups from this change: autobuild.ps1, macbuild.ps1 and build-housekeeping.ps1 each have a `.bak-20261214-maczips` copy.



| Item | Path or name |
| --- | --- |
| Mac export script | C:\Users\ethan\kinetic-refs\hub-logs\builds\macbuild.ps1 |
| Template installer | C:\Users\ethan\kinetic-refs\hub-logs\builds\install-mac-template.ps1 |
| Windows build (kick only) | autobuild.ps1, backup autobuild.ps1.bak-20261214-1015 |
| Task | KINETIC Mac Build (every 3 min and at logon, hidden, IgnoreNew, 2 h limit) |
| Retention (prune) | C:\Users\ethan\kinetic-refs\pipeline\build-housekeeping.ps1 (task KINETIC Build Housekeeping, every minute) | kinetic-refs\pipeline\bots-proxy.py, backup bots-proxy.py.bak-20261214-macdl |
| M5 copy (off) | kinetic-refs\pipeline\mac\m5-desk-copy.sh and .plist |
