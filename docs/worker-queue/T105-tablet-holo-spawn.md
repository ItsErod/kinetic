id: T105
title: Tablet: wrist device and hologram meshes
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/tablet_holo.rs crates/kinetic-client/src/tablet.rs crates/kinetic-client/src/main.rs
base: worker/pc/T104
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
WRIST TABLET FEATURE. This task overrides the general "no gameplay or visual changes" rule: you ARE allowed to add the new behavior described below, but only in the files listed. Follow the names, types and code shapes exactly. Do not rename anything.
To create a NEW file, first run: New-Item -ItemType File -Force <path> | Out-Null
then add its content with kedit using one @@APPEND block. Edit existing files with @@FIND/@@REPLACE.
In crates/kinetic-client/src/tablet.rs the plugin build() contains a marker line "// TABLET SYSTEMS". To register a system, FIND that marker line and REPLACE it with the marker line followed by your new line, so the marker stays.
Copy UI patterns (Text::new, TextFont::from_font_size(FontSize::Px(..)), Node) from crates/kinetic-client/src/hud.rs if the compiler disagrees with a shape below.

Create crates/kinetic-client/src/tablet_holo.rs. It spawns the wrist device and the hologram on the viewmodel render layer, hidden until opened.

use bevy::camera::visibility::{NoFrustumCulling, RenderLayers};
use bevy::prelude::*;
use crate::world::VIEW_LAYER;

#[derive(Component)] pub struct HoloRoot;
#[derive(Component)] pub struct TabletDevice;
#[derive(Component)] pub struct HoloPanel;
#[derive(Component)] pub struct HoloEdge;

#[derive(Resource)]
pub struct HoloMaterials { pub edge: Handle<StandardMaterial>, pub panel: Handle<StandardMaterial> }

pub const PANEL_W: f32 = 0.24;
pub const PANEL_H: f32 = 0.15;
pub const PANEL_Y: f32 = 0.11;

pub fn spawn_hologram(
    mut commands: Commands,
    mut meshes: ResMut<Assets<Mesh>>,
    mut materials: ResMut<Assets<StandardMaterial>>,
    roots: Query<Entity, With<crate::viewmodel::ViewmodelRoot>>,
    existing: Query<(), With<HoloRoot>>,
)
Body:
- if !existing.is_empty() return. let Some(root) = roots.iter().next() else return.
- edge material: StandardMaterial { base_color: Color::srgba(0.35, 0.95, 1.0, 0.0), emissive: LinearRgba::rgb(0.6, 3.0, 3.5), unlit: true, alpha_mode: AlphaMode::Blend, ..default() }
- panel material: StandardMaterial { base_color: Color::srgba(0.10, 0.60, 0.80, 0.0), emissive: LinearRgba::rgb(0.05, 0.5, 0.7), unlit: true, alpha_mode: AlphaMode::Blend, double_sided: true, cull_mode: None, ..default() }
- device material: StandardMaterial { base_color: Color::srgb(0.08, 0.09, 0.10), perceptual_roughness: 0.7, metallic: 0.6, emissive: LinearRgba::rgb(0.0, 0.25, 0.3), ..default() }
- insert resource HoloMaterials with the edge and panel handles.
- spawn the holo root: commands.spawn((HoloRoot, Transform::default(), Visibility::Hidden, RenderLayers::layer(VIEW_LAYER), ChildOf(root))).id()
- spawn children of the holo root, each with Mesh3d, MeshMaterial3d, Transform, RenderLayers::layer(VIEW_LAYER), NoFrustumCulling, ChildOf(holo):
  device: TabletDevice, Cuboid::new(0.07, 0.025, 0.10), device material, at (0.0, -0.02, 0.0)
  panel: HoloPanel, Cuboid::new(PANEL_W, PANEL_H, 0.002), panel material, at (0.0, PANEL_Y, 0.0)
  four edges, each HoloEdge with the edge material:
    top Cuboid::new(PANEL_W, 0.004, 0.004) at (0.0, PANEL_Y + PANEL_H / 2.0, 0.0)
    bottom same mesh at (0.0, PANEL_Y - PANEL_H / 2.0, 0.0)
    left Cuboid::new(0.004, PANEL_H, 0.004) at (-PANEL_W / 2.0, PANEL_Y, 0.0)
    right same mesh at (PANEL_W / 2.0, PANEL_Y, 0.0)

In main.rs FIND "mod tablet_arm;" and REPLACE with "mod tablet_arm;" followed by "mod tablet_holo;".
Register at the marker in tablet.rs: app.add_systems(Update, crate::tablet_holo::spawn_hologram);
