id: T106
title: Tablet: hologram unfold animation (wireframe to solid)
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/tablet_holo.rs crates/kinetic-client/src/tablet.rs
base: worker/pc/T105
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
WRIST TABLET FEATURE. This task overrides the general "no gameplay or visual changes" rule: you ARE allowed to add the new behavior described below, but only in the files listed. Follow the names, types and code shapes exactly. Do not rename anything.
To create a NEW file, first run: New-Item -ItemType File -Force <path> | Out-Null
then add its content with kedit using one @@APPEND block. Edit existing files with @@FIND/@@REPLACE.
In crates/kinetic-client/src/tablet.rs the plugin build() contains a marker line "// TABLET SYSTEMS". To register a system, FIND that marker line and REPLACE it with the marker line followed by your new line, so the marker stays.
Copy UI patterns (Text::new, TextFont::from_font_size(FontSize::Px(..)), Node) from crates/kinetic-client/src/hud.rs if the compiler disagrees with a shape below.

In crates/kinetic-client/src/tablet_holo.rs append:

/// Light holographic flicker around 1.0.
pub fn flicker(t: f32) -> f32 {
    0.92 + 0.08 * (t * 37.0).sin() * (t * 5.3).sin()
}

pub fn animate_hologram(
    time: Res<Time>,
    state: Res<crate::tablet::TabletState>,
    feel: Res<crate::viewmodel::Feel>,
    mats: Option<Res<HoloMaterials>>,
    mut materials: ResMut<Assets<StandardMaterial>>,
    mut roots: Query<(&mut Transform, &mut Visibility), (With<HoloRoot>, Without<HoloEdge>, Without<HoloPanel>)>,
    mut edges: Query<&mut Transform, (With<HoloEdge>, Without<HoloRoot>, Without<HoloPanel>)>,
    mut panels: Query<&mut Transform, (With<HoloPanel>, Without<HoloRoot>, Without<HoloEdge>)>,
)
Body:
- let Some(mats) = mats else return.
- let outline = state.outline(); let fill = state.fill(); let f = flicker(time.elapsed_secs());
- for each root: *visibility = if state.arm_raise() > 0.01 { Visibility::Inherited } else { Visibility::Hidden }; transform.translation = feel.hand_left + Vec3::new(0.0, 0.03, 0.0); transform.rotation = Quat::from_rotation_x(0.35);
- for each edge transform: transform.scale = Vec3::splat(outline.max(0.001));
- for each panel transform: transform.scale = Vec3::new(1.0, fill.max(0.001), 1.0);
- if let Some(mut m) = materials.get_mut(&mats.edge) { m.base_color.set_alpha(outline * f); }
- if let Some(mut m) = materials.get_mut(&mats.panel) { m.base_color.set_alpha(0.55 * fill * f); }
  (use "let Some(m)" without mut if the compiler says mut is unused; add "use bevy::color::Alpha;" if set_alpha is not found)
Result: the outline grows out of the device first, then the panel fills in to solid, and closing reverses it.

Register at the marker in tablet.rs:
        app.add_systems(Update, crate::tablet_holo::animate_hologram.after(crate::tablet_arm::tablet_arm_pose));
