//! Kestrel forward camp outside Blackwater Ridge. Non-colliding dressing only.
//! Every faction color comes from CampPalette so Bastion is a palette swap.
use bevy::camera::visibility::RenderLayers;
use bevy::prelude::*;

use crate::surface::Surfaces;
use crate::world::VIEW_LAYER;

/// Which corp owns the camp.
#[allow(dead_code)] // Bastion is selected by a future corp picker.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Corp {
    Kestrel,
    Bastion,
}

/// Faction colors for the camp. Bastion is a pure palette swap of Kestrel.
#[derive(Clone, Copy, Debug)]
pub struct CampPalette {
    pub primary: Color,
    pub glow: LinearRgba,
    pub accent: Color,
}

impl CampPalette {
    pub fn for_corp(corp: Corp) -> Self {
        match corp {
            Corp::Kestrel => Self {
                primary: Color::srgb(0.55, 0.07, 0.05),
                glow: LinearRgba::rgb(18.0, 1.4, 0.8),
                accent: Color::srgb(1.0, 0.32, 0.18),
            },
            Corp::Bastion => Self {
                primary: Color::srgb(0.05, 0.14, 0.55),
                glow: LinearRgba::rgb(0.9, 3.5, 18.0),
                accent: Color::srgb(0.30, 0.65, 1.0),
            },
        }
    }
}

/// The corp shown in this build of the hub.
pub const ACTIVE_CORP: Corp = Corp::Kestrel;
/// Blackwater Ridge base wall, looming past the end of the gauntlet.
#[allow(dead_code)]
pub const BASE_WALL_Z: f32 = 320.0;

#[allow(dead_code)]
pub struct CampKit<'a, 'w, 's> {
    pub commands: &'a mut Commands<'w, 's>,
    pub meshes: &'a mut Assets<Mesh>,
    pub materials: &'a mut Assets<StandardMaterial>,
    pub surfaces: &'a Surfaces,
    pub palette: CampPalette,
}

impl CampKit<'_, '_, '_> {
    /// Spawns a box mesh centered at position.
    pub fn cube(
        &mut self,
        position: Vec3,
        size: Vec3,
        material: &Handle<StandardMaterial>,
    ) -> Entity {
        self.commands
            .spawn((
                Mesh3d(self.meshes.add(Cuboid::new(size.x, size.y, size.z))),
                MeshMaterial3d(material.clone()),
                Transform::from_translation(position),
            ))
            .id()
    }

    /// Emissive material in the faction glow color, scaled by strength.
    pub fn glow(&mut self, strength: f32) -> Handle<StandardMaterial> {
        let g = self.palette.glow;
        self.materials.add(StandardMaterial {
            base_color: self.palette.primary,
            emissive: LinearRgba::rgb(g.red * strength, g.green * strength, g.blue * strength),
            ..default()
        })
    }

    /// Point light visible to the world and the view model layer.
    pub fn lamp(&mut self, position: Vec3, color: Color, intensity: f32, range: f32) {
        self.commands.spawn((
            PointLight {
                color,
                intensity,
                range,
                radius: 0.3,
                shadow_maps_enabled: false,
                ..default()
            },
            Transform::from_translation(position),
            RenderLayers::from_layers(&[0, VIEW_LAYER]),
        ));
    }
}

pub fn spawn(
    mut commands: Commands,
    surfaces: Res<Surfaces>,
    mut meshes: ResMut<Assets<Mesh>>,
    mut materials: ResMut<Assets<StandardMaterial>>,
) {
    let mut kit = CampKit {
        commands: &mut commands,
        meshes: &mut meshes,
        materials: &mut materials,
        surfaces: &surfaces,
        palette: CampPalette::for_corp(ACTIVE_CORP),
    };
    spawn_ground(&mut kit);
}

/// Wet asphalt apron around the hangar slab. Pieces avoid the gauntlet lane along +Z.
fn spawn_ground(kit: &mut CampKit) {
    let wet = kit.materials.add(StandardMaterial {
        base_color: Color::srgb(0.035, 0.037, 0.04),
        perceptual_roughness: 0.12,
        reflectance: 0.6,
        ..default()
    });
    // (center x, center z, size x, size z)
    let pieces = [
        (-115.0_f32, 60.0_f32, 170.0_f32, 360.0_f32),
        (115.0, 60.0, 170.0, 360.0),
        (0.0, -70.0, 60.0, 80.0),
    ];
    for (x, z, sx, sz) in pieces {
        kit.cube(Vec3::new(x, -0.06, z), Vec3::new(sx, 0.1, sz), &wet);
    }
    // Faction glow strips where the apron meets the hangar slab.
    let strip = kit.glow(0.6);
    for x in [-29.6_f32, 29.6] {
        kit.cube(
            Vec3::new(x, 0.02, -2.0),
            Vec3::new(0.12, 0.04, 52.0),
            &strip,
        );
    }
    let accent = kit.palette.accent;
    kit.lamp(Vec3::new(-31.0, 6.0, 20.0), accent, 60_000.0, 22.0);
    kit.lamp(Vec3::new(31.0, 6.0, 20.0), accent, 60_000.0, 22.0);
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn bastion_is_a_palette_swap() {
        let k = CampPalette::for_corp(Corp::Kestrel);
        let b = CampPalette::for_corp(Corp::Bastion);
        assert!(k.glow.red > k.glow.blue);
        assert!(b.glow.blue > b.glow.red);
    }
}
