id: T102
title: Tablet: state resource, tabs and plugin
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/tablet.rs crates/kinetic-client/src/main.rs
base: worker/pc/T101
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
WRIST TABLET FEATURE. This task overrides the general "no gameplay or visual changes" rule: you ARE allowed to add the new behavior described below, but only in the files listed. Follow the names, types and code shapes exactly. Do not rename anything.
To create a NEW file, first run: New-Item -ItemType File -Force <path> | Out-Null
then add its content with kedit using one @@APPEND block. Edit existing files with @@FIND/@@REPLACE.
In crates/kinetic-client/src/tablet.rs the plugin build() contains a marker line "// TABLET SYSTEMS". To register a system, FIND that marker line and REPLACE it with the marker line followed by your new line, so the marker stays.
Copy UI patterns (Text::new, TextFont::from_font_size(FontSize::Px(..)), Node) from crates/kinetic-client/src/hud.rs if the compiler disagrees with a shape below.

Create crates/kinetic-client/src/tablet.rs with this content (fill the method bodies as described):

//! Wrist tablet state machine. Opening raises the arm, then the hologram builds.
#![allow(dead_code)]

use bevy::prelude::*;

pub const RAISE_SECS: f32 = 0.45;
pub const LOWER_SECS: f32 = 0.30;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum TabletPhase { #[default] Closed, Raising, Open, Lowering }

#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum TabletTab { #[default] Loadout, Gunsmith, Logs, Map, Settings }

impl TabletTab {
    pub const ALL: [TabletTab; 5] = [TabletTab::Loadout, TabletTab::Gunsmith, TabletTab::Logs, TabletTab::Map, TabletTab::Settings];
    pub fn label(self) -> &'static str   // "LOADOUT", "GUNSMITH", "LOGS", "MAP", "SETTINGS"
    pub fn index(self) -> usize          // 0..=4 in ALL order
    pub fn from_index(index: usize) -> TabletTab   // index % 5 into ALL
}

#[derive(Resource, Debug, Clone, Default)]
pub struct TabletState {
    pub phase: TabletPhase,
    /// 0.0 fully closed, 1.0 fully open.
    pub progress: f32,
    pub tab: TabletTab,
}

fn smooth(x: f32) -> f32 { let x = x.clamp(0.0, 1.0); x * x * (3.0 - 2.0 * x) }

impl TabletState {
    /// Closed or Lowering -> Raising. Raising or Open -> Lowering.
    pub fn toggle(&mut self)
    /// Raising or Open -> Lowering. Otherwise no change.
    pub fn close(&mut self)
    /// Raising: progress += dt / RAISE_SECS, at >= 1.0 set progress 1.0 and phase Open.
    /// Lowering: progress -= dt / LOWER_SECS, at <= 0.0 set progress 0.0 and phase Closed.
    /// Closed and Open: no change.
    pub fn step(&mut self, dt: f32)
    /// True in every phase except Closed.
    pub fn blocks_fire(&self) -> bool
    /// True in Raising or Open (accepts tab and menu keys).
    pub fn accepts_input(&self) -> bool
    /// Arm raise amount: smooth(progress / 0.5).
    pub fn arm_raise(&self) -> f32
    /// Hologram build amount: ((progress - 0.4) / 0.6).clamp(0.0, 1.0).
    pub fn hologram(&self) -> f32
    /// Wireframe outline amount: smooth(hologram() / 0.5).
    pub fn outline(&self) -> f32
    /// Solid fill amount: smooth((hologram() - 0.5) / 0.5).
    pub fn fill(&self) -> f32
}

pub struct TabletPlugin;

impl Plugin for TabletPlugin {
    fn build(&self, app: &mut App) {
        app.init_resource::<TabletState>();
        // TABLET SYSTEMS
    }
}

Then in crates/kinetic-client/src/main.rs:
1. FIND the line "mod surface;" and REPLACE with "mod surface;" followed by a new line "mod tablet;".
2. FIND the line ".insert_resource(Time::<Fixed>::from_hz(128.0))" and REPLACE with that same line followed by a new line ".add_plugins(tablet::TabletPlugin)".
