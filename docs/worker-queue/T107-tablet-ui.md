id: T107
title: Tablet: UI panel, tab bar, scanlines, tab keys
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/tablet_ui.rs crates/kinetic-client/src/tablet.rs crates/kinetic-client/src/main.rs
base: worker/pc/T106
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
WRIST TABLET FEATURE. This task overrides the general "no gameplay or visual changes" rule: you ARE allowed to add the new behavior described below, but only in the files listed. Follow the names, types and code shapes exactly. Do not rename anything.
To create a NEW file, first run: New-Item -ItemType File -Force <path> | Out-Null
then add its content with kedit using one @@APPEND block. Edit existing files with @@FIND/@@REPLACE.
In crates/kinetic-client/src/tablet.rs the plugin build() contains a marker line "// TABLET SYSTEMS". To register a system, FIND that marker line and REPLACE it with the marker line followed by your new line, so the marker stays.
Copy UI patterns (Text::new, TextFont::from_font_size(FontSize::Px(..)), Node) from crates/kinetic-client/src/hud.rs if the compiler disagrees with a shape below.

Create crates/kinetic-client/src/tablet_ui.rs:

use bevy::prelude::*;
use crate::tablet::{TabletState, TabletTab};

pub const HOLO_CYAN: Color = Color::srgba(0.45, 0.95, 1.0, 1.0);
pub const HOLO_RED: Color = Color::srgba(1.0, 0.32, 0.28, 1.0);
pub const HOLO_BG_ALPHA: f32 = 0.55;
pub const SCANLINES: usize = 28;

#[derive(Component)] pub struct TabletUiRoot;
#[derive(Component)] pub struct TabletTabLabel(pub TabletTab);
#[derive(Component)] pub struct TabletContentText;
#[derive(Component)] pub struct TabletScanline;

pub fn spawn_tablet_ui(mut commands: Commands)
- root: (TabletUiRoot, Node { position_type: PositionType::Absolute, left: Val::Percent(30.0), top: Val::Percent(18.0), width: Val::Percent(40.0), height: Val::Percent(56.0), flex_direction: FlexDirection::Column, row_gap: Val::Px(10.0), padding: UiRect::all(Val::Px(16.0)), border: UiRect::all(Val::Px(2.0)), ..default() }, BackgroundColor(Color::srgba(0.02, 0.10, 0.14, HOLO_BG_ALPHA)), BorderColor::all(HOLO_CYAN), Visibility::Hidden)
- children of root, in order (use ChildOf(root) or with_children):
  1. tab bar Node { flex_direction: FlexDirection::Row, column_gap: Val::Px(18.0), ..default() } with one child per TabletTab::ALL: (Text::new(format!("{} {}", tab.index() + 1, tab.label())), TextFont::from_font_size(FontSize::Px(18.0)), TextColor(HOLO_CYAN), TabletTabLabel(tab))
  2. divider Node { height: Val::Px(2.0), ..default() } with BackgroundColor(HOLO_CYAN.with_alpha(0.6))
  3. content (Text::new(""), TextFont::from_font_size(FontSize::Px(16.0)), TextColor(HOLO_CYAN), TabletContentText)
  4. footer (Text::new("TAB close   1-5 tabs   ARROWS select"), TextFont::from_font_size(FontSize::Px(12.0)), TextColor(HOLO_RED))
  5. for i in 0..SCANLINES: (TabletScanline, Node { position_type: PositionType::Absolute, left: Val::Px(0.0), width: Val::Percent(100.0), height: Val::Px(1.0), top: Val::Percent(i as f32 * 100.0 / SCANLINES as f32), ..default() }, BackgroundColor(HOLO_CYAN.with_alpha(0.06)))

pub fn tablet_tab_keys(keys: Res<ButtonInput<KeyCode>>, mut state: ResMut<TabletState>)
- if !state.accepts_input() return. Digit1..Digit5 just_pressed set state.tab = TabletTab::from_index(0..4).

pub fn update_tablet_ui(
    time: Res<Time>,
    state: Res<TabletState>,
    mut roots: Query<(&mut Visibility, &mut BackgroundColor), (With<TabletUiRoot>, Without<TabletScanline>)>,
    mut labels: Query<(&TabletTabLabel, &mut TextColor)>,
    mut lines: Query<&mut BackgroundColor, (With<TabletScanline>, Without<TabletUiRoot>)>,
)
- let fill = state.fill(); let f = crate::tablet_holo::flicker(time.elapsed_secs());
- root: visibility Inherited if fill > 0.01 else Hidden; background alpha = HOLO_BG_ALPHA * fill * f (Color::srgba(0.02, 0.10, 0.14, ..)).
- labels: active tab (label.0 == state.tab) TextColor(Color::WHITE.with_alpha(fill)), others TextColor(HOLO_CYAN.with_alpha(0.55 * fill)).
- scanlines: BackgroundColor(HOLO_CYAN.with_alpha(0.06 * fill * f)).

In main.rs FIND "mod tablet_holo;" and REPLACE with "mod tablet_holo;" followed by "mod tablet_ui;".
Register at the marker in tablet.rs:
        app.add_systems(Startup, crate::tablet_ui::spawn_tablet_ui);
        app.add_systems(Update, (crate::tablet_ui::tablet_tab_keys, crate::tablet_ui::update_tablet_ui).chain());
