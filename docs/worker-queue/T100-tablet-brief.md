id: T100
title: Tablet: write docs/TABLET_BRIEF.md
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: docs/TABLET_BRIEF.md
base: origin/anim-pass
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
WRIST TABLET FEATURE. This task overrides the general "no gameplay or visual changes" rule: you ARE allowed to add the new behavior described below, but only in the files listed. Follow the names, types and code shapes exactly. Do not rename anything.
To create a NEW file, first run: New-Item -ItemType File -Force <path> | Out-Null
then add its content with kedit using one @@APPEND block. Edit existing files with @@FIND/@@REPLACE.
In crates/kinetic-client/src/tablet.rs the plugin build() contains a marker line "// TABLET SYSTEMS". To register a system, FIND that marker line and REPLACE it with the marker line followed by your new line, so the marker stays.
Copy UI patterns (Text::new, TextFont::from_font_size(FontSize::Px(..)), Node) from crates/kinetic-client/src/hud.rs if the compiler disagrees with a shape below.

Create the new file docs/TABLET_BRIEF.md with EXACTLY the text between the BEGIN and END lines below (do not include those two lines). Markdown only, no code changes.
BEGIN
# KINETIC wrist tablet brief

Status: v0.2.0 feature, built in small chunks by the local PC worker (tasks T100 to T112).

## What it is
A hybrid rugged wrist device on the left forearm that projects a holographic panel. It is the in-world menu for loadout, gunsmith, story logs, map and settings.

## Controls
- Tab (default, rebindable as keybinds.tablet in settings.ron) opens and closes the tablet. Esc also closes it.
- While open: number keys 1 to 5 pick a tab, arrow keys move and change selections.
- While open the player can move, jump and slide but cannot fire, aim, reload or switch weapons.

## Feel
1. Press Tab: the left arm raises the wrist into view (about 0.2 s).
2. The hologram builds out of the device: a cyan wireframe outline grows first, then the panel fills in to solid. This is the nanobot live assembly look (wireframe that fills in to solid).
3. Closing plays it in reverse, faster.
4. Style: cyan holographic UI with red accents, readable text, subtle scanlines and a light flicker.

## Tabs (across the top)
1. Loadout: primary, sidearm, blade, grenade and gadget picks (placeholder option names for now).
2. Gunsmith: placeholder, attachment swaps come later.
3. Logs: story tablet logs, Kestrel, Bastion and recovered NFR archive entries, loaded from RON.
4. Map: placeholder showing Blackwater Ridge and the player position.
5. Settings: read-only summary of key settings, full editor later.

## Code layout
- kinetic-protocol/src/settings.rs: Keybinds.tablet, default "Tab".
- kinetic-protocol/src/tablet_logs.rs and kinetic-protocol/data/tablet_logs.ron: TabletLog data.
- kinetic-client/src/tablet.rs: TabletPhase, TabletTab, TabletState, TabletPlugin, toggle_tablet.
- kinetic-client/src/tablet_arm.rs: arm raise pose written into viewmodel::Feel after viewmodel::animate.
- kinetic-client/src/tablet_holo.rs: device and hologram meshes on the viewmodel render layer, unfold animation.
- kinetic-client/src/tablet_ui.rs: UI panel, tab bar, scanlines, tab keys.
- kinetic-client/src/tablet_tabs.rs: tab content (loadout, logs, gunsmith, map, settings).
- kinetic-client/src/input.rs: blocks fire, aim, reload and weapon switching while the tablet is up.

## Later (not in these chunks)
Real loadout wiring into the sim, gunsmith attachments, a real map, an interactive settings editor, mouse cursor support, corp-filtered logs once corp choice exists, sound effects.
END
