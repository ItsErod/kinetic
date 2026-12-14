id: T112
title: Tablet: state machine and tab content tests
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/tablet.rs crates/kinetic-client/src/tablet_tabs.rs
base: worker/pc/T111
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
WRIST TABLET FEATURE. This task overrides the general "no gameplay or visual changes" rule: you ARE allowed to add the new behavior described below, but only in the files listed. Follow the names, types and code shapes exactly. Do not rename anything.
To create a NEW file, first run: New-Item -ItemType File -Force <path> | Out-Null
then add its content with kedit using one @@APPEND block. Edit existing files with @@FIND/@@REPLACE.
In crates/kinetic-client/src/tablet.rs the plugin build() contains a marker line "// TABLET SYSTEMS". To register a system, FIND that marker line and REPLACE it with the marker line followed by your new line, so the marker stays.
Copy UI patterns (Text::new, TextFont::from_font_size(FontSize::Px(..)), Node) from crates/kinetic-client/src/hud.rs if the compiler disagrees with a shape below.

Tests only. Do not change non-test code.
1. Append to crates/kinetic-client/src/tablet.rs:
#[cfg(test)]
mod tablet_tests {
    use super::*;
    // starts_closed: TabletState::default() is Closed, progress 0, blocks_fire false, arm_raise 0, fill 0.
    // toggle_raises_then_opens: toggle -> Raising and blocks_fire true; step(RAISE_SECS + 0.01) -> Open, progress 1, fill 1, outline 1.
    // toggle_again_lowers_then_closes: from Open, toggle -> Lowering; step(LOWER_SECS + 0.01) -> Closed, progress 0, blocks_fire false.
    // close_ignores_closed: close() on Closed stays Closed.
    // reverse_mid_raise: toggle, step(RAISE_SECS * 0.5), toggle -> Lowering with progress between 0 and 1.
    // outline_before_fill: at progress 0.7 outline() > fill().
    // arm_before_hologram: at progress 0.3 arm_raise() > 0 and hologram() == 0.
    // tab_index_roundtrip: for tab in TabletTab::ALL, TabletTab::from_index(tab.index()) == tab; from_index(7) == TabletTab::Logs.
}
2. Append to crates/kinetic-client/src/tablet_tabs.rs:
#[cfg(test)]
mod tablet_tabs_tests {
    use super::*;
    // cycle_wraps: cycle(0, 5, -1) == 4, cycle(4, 5, 1) == 0, cycle(0, 0, 1) == 0.
    // loadout_marks_selected_row: default loadout_text contains "> PRIMARY" and "VK-12 Carbine".
    // logs_text_shows_first_kestrel_log: TabletLogView::default() text contains "[KESTREL]" and "KT-LOG 0.03".
    // settings_text_shows_tab_key: settings_text(&kinetic_protocol::Settings::default()) contains "TABLET KEY  Tab".
}
