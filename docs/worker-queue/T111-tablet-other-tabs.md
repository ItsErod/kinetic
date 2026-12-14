id: T111
title: Tablet: Gunsmith, Map and Settings tabs
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/tablet_tabs.rs crates/kinetic-client/src/tablet.rs
base: worker/pc/T110
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
WRIST TABLET FEATURE. This task overrides the general "no gameplay or visual changes" rule: you ARE allowed to add the new behavior described below, but only in the files listed. Follow the names, types and code shapes exactly. Do not rename anything.
To create a NEW file, first run: New-Item -ItemType File -Force <path> | Out-Null
then add its content with kedit using one @@APPEND block. Edit existing files with @@FIND/@@REPLACE.
In crates/kinetic-client/src/tablet.rs the plugin build() contains a marker line "// TABLET SYSTEMS". To register a system, FIND that marker line and REPLACE it with the marker line followed by your new line, so the marker stays.
Copy UI patterns (Text::new, TextFont::from_font_size(FontSize::Px(..)), Node) from crates/kinetic-client/src/hud.rs if the compiler disagrees with a shape below.

In crates/kinetic-client/src/tablet_tabs.rs add:

pub fn gunsmith_text() -> String
    "GUNSMITH\n\nNanobot attachment bench offline.\nAttachment swaps arrive in a later build."

/// "BLACKWATER RIDGE  //  SECTOR MAP\n\nPOSITION  X {:.1}  Y {:.1}  Z {:.1}\n\nFull tactical map arrives in a later build."
pub fn map_text(x: f32, y: f32, z: f32) -> String

/// "SETTINGS\n\nMOUSE SENSITIVITY  {:.4}\nFOV  {:.0}\nMASTER VOLUME  {:.0}%\nTABLET KEY  {}\n\nFull settings editor arrives in a later build. Edit settings.ron for now."
/// using mouse_sensitivity, fov_degrees, master_volume * 100.0 and keybinds.tablet.
pub fn settings_text(settings: &kinetic_protocol::Settings) -> String

pub fn other_tabs_content(state: Res<TabletState>, game: Res<crate::Game>, mut texts: Query<&mut Text, With<TabletContentText>>)
- match state.tab: Gunsmith => gunsmith_text(); Map => map_text from game.sim.player.pos (use its .x .y .z); Settings => settings_text(&game.settings); Loadout and Logs => return.
- write *text = Text::new(..) for each text.

Register at the marker in tablet.rs:
        app.add_systems(Update, crate::tablet_tabs::other_tabs_content);
