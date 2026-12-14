id: T103
title: Tablet: Tab toggle, Esc close, block shooting
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/tablet.rs crates/kinetic-client/src/input.rs
base: worker/pc/T102
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
WRIST TABLET FEATURE. This task overrides the general "no gameplay or visual changes" rule: you ARE allowed to add the new behavior described below, but only in the files listed. Follow the names, types and code shapes exactly. Do not rename anything.
To create a NEW file, first run: New-Item -ItemType File -Force <path> | Out-Null
then add its content with kedit using one @@APPEND block. Edit existing files with @@FIND/@@REPLACE.
In crates/kinetic-client/src/tablet.rs the plugin build() contains a marker line "// TABLET SYSTEMS". To register a system, FIND that marker line and REPLACE it with the marker line followed by your new line, so the marker stays.
Copy UI patterns (Text::new, TextFont::from_font_size(FontSize::Px(..)), Node) from crates/kinetic-client/src/hud.rs if the compiler disagrees with a shape below.

A. In crates/kinetic-client/src/input.rs:
1. Change "fn just(" to "pub(crate) fn just(" (the helper near the bottom).
2. In fn keycode, after the line "Space" => KeyCode::Space, add: "Tab" => KeyCode::Tab,
3. In pub fn simulate add a parameter "tablet: Res<crate::tablet::TabletState>," after "mut latch: ResMut<Latch>,". At the top of the body add "let tablet_up = tablet.blocks_fire();". In the PlayerInput literal change these fields:
        fire: held(&keys, &mouse_buttons, &binds.fire) && !tablet_up,
        fire_pressed: latch.fire_pressed && !tablet_up,
        aim: held(&keys, &mouse_buttons, &binds.aim) && !tablet_up,
        reload_pressed: latch.reload_pressed && !tablet_up,
        weapon_slot: latch.weapon_slot.take().filter(|_| !tablet_up),
   Leave every other field as it is (the player can still move, jump, slide and grapple).
4. In pub fn look_and_buttons add a parameter "tablet: Option<Res<crate::tablet::TabletState>>," after "mut latch: ResMut<Latch>,". Change "if keys.just_pressed(KeyCode::Escape) {" to:
    if keys.just_pressed(KeyCode::Escape) && !tablet.as_ref().is_some_and(|t| t.blocks_fire()) {
   so Esc closes the tablet instead of releasing the mouse. Also change "if just(&keys, &mouse_buttons, &binds.inspect) {" to "if just(&keys, &mouse_buttons, &binds.inspect) && !tablet.as_ref().is_some_and(|t| t.blocks_fire()) {".

B. In crates/kinetic-client/src/tablet.rs add after the TabletState impl:

pub fn toggle_tablet(
    time: Res<Time>,
    game: Res<crate::Game>,
    keys: Res<ButtonInput<KeyCode>>,
    mouse: Res<ButtonInput<MouseButton>>,
    mut state: ResMut<TabletState>,
) {
    if crate::input::just(&keys, &mouse, &game.settings.keybinds.tablet) {
        state.toggle();
    } else if keys.just_pressed(KeyCode::Escape) {
        state.close();
    }
    state.step(time.delta_secs());
}

Register it at the marker: app.add_systems(Update, toggle_tablet.run_if(crate::visual_review::interactive));
