id: T108
title: Tablet: Loadout tab
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/tablet_tabs.rs crates/kinetic-client/src/tablet.rs crates/kinetic-client/src/main.rs
base: worker/pc/T107
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
WRIST TABLET FEATURE. This task overrides the general "no gameplay or visual changes" rule: you ARE allowed to add the new behavior described below, but only in the files listed. Follow the names, types and code shapes exactly. Do not rename anything.
To create a NEW file, first run: New-Item -ItemType File -Force <path> | Out-Null
then add its content with kedit using one @@APPEND block. Edit existing files with @@FIND/@@REPLACE.
In crates/kinetic-client/src/tablet.rs the plugin build() contains a marker line "// TABLET SYSTEMS". To register a system, FIND that marker line and REPLACE it with the marker line followed by your new line, so the marker stays.
Copy UI patterns (Text::new, TextFont::from_font_size(FontSize::Px(..)), Node) from crates/kinetic-client/src/hud.rs if the compiler disagrees with a shape below.

Create crates/kinetic-client/src/tablet_tabs.rs:

//! Content for each wrist tablet tab. Text builders are pure so they can be tested.

use bevy::prelude::*;
use crate::tablet::{TabletState, TabletTab};
use crate::tablet_ui::TabletContentText;

pub const LOADOUT_ROWS: [&str; 5] = ["PRIMARY", "SIDEARM", "BLADE", "GRENADE", "GADGET"];
/// Placeholder names until the loadout is wired into the sim.
pub const LOADOUT_OPTIONS: [&[&str]; 5] = [
    &["VK-12 Carbine", "Rook SMG", "Halberd DMR", "Breaker Shotgun"],
    &["P9 Sidearm", "Mag-6 Revolver"],
    &["Combat Knife", "Mono Blade"],
    &["Frag", "Arc Charge", "Smoke"],
    &["Grapple", "Pulse Scanner", "Deploy Cover"],
];

#[derive(Resource, Debug, Clone, Default, PartialEq, Eq)]
pub struct TabletLoadout { pub row: usize, pub picks: [usize; 5] }

/// Wraps index + delta into 0..len. len 0 returns 0.
pub fn cycle(index: usize, len: usize, delta: i32) -> usize
    (use (index as i32 + delta).rem_euclid(len as i32) as usize)

/// One line per row: "> PRIMARY   < VK-12 Carbine >" for the selected row, "  SIDEARM   P9 Sidearm" for others. Header line "LOADOUT" then a blank line first. Lines joined with "\n".
pub fn loadout_text(loadout: &TabletLoadout) -> String

pub fn loadout_keys(keys: Res<ButtonInput<KeyCode>>, state: Res<TabletState>, mut loadout: ResMut<TabletLoadout>)
- only when state.accepts_input() && state.tab == TabletTab::Loadout.
- ArrowUp / ArrowDown: loadout.row = cycle(row, 5, -1 / +1).
- ArrowLeft / ArrowRight: picks[row] = cycle(picks[row], LOADOUT_OPTIONS[row].len(), -1 / +1).

pub fn loadout_content(state: Res<TabletState>, loadout: Res<TabletLoadout>, mut texts: Query<&mut Text, With<TabletContentText>>)
- only when state.tab == TabletTab::Loadout: for each text, *text = Text::new(loadout_text(&loadout)).

In main.rs FIND "mod tablet_holo;" and REPLACE with "mod tablet_holo;" followed by "mod tablet_tabs;".
Register at the marker in tablet.rs:
        app.init_resource::<crate::tablet_tabs::TabletLoadout>();
        app.add_systems(Update, (crate::tablet_tabs::loadout_keys, crate::tablet_tabs::loadout_content).chain());
