//! Training-facility and gauntlet map schema, plus the shipped course.

use serde::{Deserialize, Serialize};

/// Plain vector so RON stays stable if the math crate changes.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct Vec3 {
    pub x: f32,
    pub y: f32,
    pub z: f32,
}

impl Vec3 {
    pub const fn new(x: f32, y: f32, z: f32) -> Self {
        Self { x, y, z }
    }

    pub fn to_array(self) -> [f32; 3] {
        [self.x, self.y, self.z]
    }
}

/// Axis-aligned box. `min` is the low corner, `max` the high corner.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct Aabb {
    pub min: Vec3,
    pub max: Vec3,
}

impl Aabb {
    pub fn new(min: Vec3, max: Vec3) -> Self {
        Self { min, max }
    }
}

/// Visual family for a solid or a prop.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum SurfaceMaterial {
    Concrete,
    Steel,
    Rubber,
    CyanAccent,
    AmberAccent,
    Holo,
    Hazard,
}

/// Collidable box.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SolidDef {
    pub min: Vec3,
    pub max: Vec3,
    pub material: SurfaceMaterial,
}

/// A ramp whose deck height interpolates along Z.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SlopeDef {
    pub x_min: f32,
    pub x_max: f32,
    pub z_min: f32,
    pub z_max: f32,
    pub y_at_z_min: f32,
    pub y_at_z_max: f32,
}

/// Static hologram or a pop-up that arms from proximity or speed.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum TargetKind {
    Static,
    Popup,
}

/// Describes a target with health, required status, and trigger conditions.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TargetDef {
    pub id: String,
    pub kind: TargetKind,
    pub body_min: Vec3,
    pub body_max: Vec3,
    pub head_min: Vec3,
    pub head_max: Vec3,
    pub hp: f32,
    /// Static targets with `required` add a miss if they are never broken.
    /// Pop-ups add a miss only after they arm, unless `required` is also set.
    pub required: bool,
    pub trigger_radius: f32,
    pub trigger_speed: f32,
    /// Practice targets return after this many seconds. Zero stays broken.
    #[serde(default)]
    pub respawn_seconds: f32,
}

/// Describes a checkpoint with spawn position and area.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CheckpointDef {
    pub id: String,
    pub min: Vec3,
    pub max: Vec3,
    pub spawn: Vec3,
}

/// Non-colliding dressing: stations, gate dressings, light strips, labels.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum PropKind {
    Bench,
    Locker,
    HoloWall,
    GatePillar,
    LightStrip,
    Marker,
    Pillar,
}

/// Describes a prop with kind, position, size, label, and orientation.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PropDef {
    pub kind: PropKind,
    pub position: Vec3,
    pub size: Vec3,
    pub label: String,
    #[serde(default)]
    pub yaw: f32,
}

/// Describes a map definition including various elements like solids, slopes, targets, and props.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MapDef {
    pub id: String,
    pub display_name: String,
    pub spawn: Vec3,
    pub spawn_yaw: f32,
    /// Where an instant gauntlet restart places the runner.
    pub gate_spawn: Vec3,
    pub gate_yaw: f32,
    pub solids: Vec<SolidDef>,
    pub slopes: Vec<SlopeDef>,
    pub targets: Vec<TargetDef>,
    pub pitfalls: Vec<Aabb>,
    pub checkpoints: Vec<CheckpointDef>,
    pub launch_gate: Aabb,
    pub finish: Aabb,
    pub props: Vec<PropDef>,
}

/// Loads a map definition from RON formatted text.
pub fn load_map_ron(text: &str) -> Result<MapDef, String> {
    ron::from_str(text).map_err(|err| err.to_string())
}

/// Daytime training hub plus a one-direction gauntlet along +Z.
///
/// A skilled pass lands near 25 seconds. A clean but careful pass lands
/// near 40 seconds before miss penalties. Editing
/// `assets/data/maps/training_facility.ron` overrides this builtin.
pub fn training_facility() -> MapDef {
    // Initializes an empty vector to store SolidDef objects.
    let mut solids = Vec::new();
    // Initializes an empty vector to store PropDef objects.
    let mut props = Vec::new();
    // Initializes an empty vector to store TargetDef objects.
    let mut targets = Vec::new();

    // Hub slab.
    solids.push(solid(
        (-28.0, -1.2, -28.0),
        (28.0, 0.0, 24.0),
        SurfaceMaterial::Concrete,
    ));

    // Camp furniture, matching the Sato counter and ARGUS housings in camp.rs.
    solids.push(solid(
        (-27.05, 0.0, 16.7),
        (-26.15, 1.0, 19.3),
        SurfaceMaterial::Steel,
    ));
    for x in [-27.3_f32, 27.3] {
        solids.push(solid(
            (x - 0.3, 0.0, 10.55),
            (x + 0.3, 1.5, 11.05),
            SurfaceMaterial::Steel,
        ));
    }

    // Firing range backstop and lane walls.
    solids.push(solid(
        (-23.0, 0.0, -24.6),
        (-9.0, 3.6, -23.8),
        SurfaceMaterial::Steel,
    ));
    for x in [-19.0_f32, -15.0] {
        solids.push(solid(
            (x, 0.0, -23.6),
            (x + 0.18, 1.25, -8.0),
            SurfaceMaterial::Steel,
        ));
    }
    // Recoil wall lip, the bright strip shooters actually aim at.
    solids.push(solid(
        (-22.6, 1.15, -23.78),
        (-9.4, 1.28, -23.7),
        SurfaceMaterial::Hazard,
    ));

    // Parkour practice walls.
    solids.push(solid(
        (14.0, 0.0, -6.0),
        (14.55, 5.2, 12.0),
        SurfaceMaterial::Concrete,
    ));
    solids.push(solid(
        (18.2, 0.0, -6.0),
        (18.75, 5.2, 12.0),
        SurfaceMaterial::Concrete,
    ));
    // Low vault and a taller mantle in the hub.
    solids.push(solid(
        (7.6, 0.0, -1.0),
        (10.4, 0.82, 1.2),
        SurfaceMaterial::Steel,
    ));
    solids.push(solid(
        (7.6, 0.0, 3.4),
        (10.4, 1.72, 5.4),
        SurfaceMaterial::Steel,
    ));
    // Grapple towers.
    solids.push(solid(
        (-9.2, 0.0, -1.2),
        (-7.0, 7.4, 1.0),
        SurfaceMaterial::Steel,
    ));
    solids.push(solid(
        (-9.2, 0.0, -14.0),
        (-7.0, 6.2, -11.8),
        SurfaceMaterial::Steel,
    ));

    // Stations. The meshes block movement so they read as real furniture.
    solids.push(solid(
        (4.6, 0.0, 7.2),
        (7.6, 1.02, 9.6),
        SurfaceMaterial::Steel,
    ));
    solids.push(solid(
        (8.2, 0.0, 7.0),
        (9.5, 2.25, 9.8),
        SurfaceMaterial::Steel,
    ));
    solids.push(solid(
        (-7.5, 0.0, -26.4),
        (7.5, 4.4, -25.7),
        SurfaceMaterial::Steel,
    ));

    props.push(prop(
        PropKind::Bench,
        (6.1, 1.08, 8.4),
        (2.8, 0.08, 2.2),
        "GUNSMITH // v0.2.0",
    ));
    props.push(prop(
        PropKind::Locker,
        (8.85, 1.2, 8.4),
        (1.15, 2.1, 2.4),
        "ARMOR LOCKER // v0.2.0",
    ));
    props.push(prop(
        PropKind::HoloWall,
        (0.0, 2.3, -26.05),
        (14.4, 3.6, 0.12),
        "LEADERBOARD // v0.2.0",
    ));
    props.push(prop(
        PropKind::Marker,
        (-16.0, 2.4, -16.0),
        (0.08, 0.5, 3.2),
        "FIRING RANGE",
    ));
    props.push(prop(
        PropKind::Marker,
        (16.4, 3.2, 3.0),
        (0.08, 0.4, 2.4),
        "PARKOUR BAY",
    ));

    // Launch gate dressing. The volume itself is a trigger, not a solid.
    props.push(prop(
        PropKind::GatePillar,
        (-2.35, 1.8, 20.0),
        (0.28, 3.6, 0.28),
        "GAUNTLET",
    ));
    props.push(prop(
        PropKind::GatePillar,
        (2.35, 1.8, 20.0),
        (0.28, 3.6, 0.28),
        "",
    ));
    props.push(prop(
        PropKind::LightStrip,
        (0.0, 3.55, 20.0),
        (4.4, 0.08, 0.18),
        "LAUNCH",
    ));

    // Course floor, one-way along +Z. 20 -> 168 flat, then the slide valley,
    // then the deck returns before the grapple gap.
    solids.push(solid(
        (-3.4, -0.5, 20.0),
        (3.4, 0.0, 167.55),
        SurfaceMaterial::Concrete,
    ));
    // Valley floor.
    solids.push(solid(
        (-3.4, -4.6, 198.0),
        (3.4, -4.0, 214.0),
        SurfaceMaterial::Concrete,
    ));
    // Far deck from the top of the uphill ramp through the finish.
    solids.push(solid(
        (-3.4, -0.5, 244.0),
        (3.4, 0.0, 250.0),
        SurfaceMaterial::Concrete,
    ));
    solids.push(solid(
        (-3.4, -0.5, 274.0),
        (3.4, 0.0, 360.0),
        SurfaceMaterial::Concrete,
    ));

    // Boundary walls. The wall-run canyon uses its own taller blades.
    add_bounds(&mut solids, 24.0, 104.0, 3.4, 2.4);
    // Valley walls drop with the slide so the runner cannot fall off the ramp.
    solids.push(solid(
        (-3.75, -5.0, 164.0),
        (-3.4, 2.8, 248.0),
        SurfaceMaterial::Concrete,
    ));
    solids.push(solid(
        (3.4, -5.0, 164.0),
        (3.75, 2.8, 248.0),
        SurfaceMaterial::Concrete,
    ));
    add_bounds(&mut solids, 276.0, 356.0, 3.4, 2.4);

    // Wall-run canyon. Inner blades sit inside a wider corridor.
    add_bounds(&mut solids, 104.0, 164.0, 5.2, 3.2);
    solids.push(solid(
        (-3.55, 0.0, 108.0),
        (-2.95, 6.4, 158.0),
        SurfaceMaterial::Concrete,
    ));
    solids.push(solid(
        (2.95, 0.0, 108.0),
        (3.55, 6.4, 158.0),
        SurfaceMaterial::Concrete,
    ));
    props.push(prop(
        PropKind::LightStrip,
        (0.0, 0.04, 132.0),
        (1.2, 0.02, 18.0),
        "",
    ));

    // Slide tunnel ceiling. Clearance fits a slide, not a standing capsule.
    // Clearance is about 0.98 m: a slide fits, a standing capsule does not.
    solids.push(solid(
        (-3.2, -3.02, 200.0),
        (3.2, -2.2, 212.0),
        SurfaceMaterial::Steel,
    ));
    props.push(prop(
        PropKind::Marker,
        (0.0, -2.4, 206.0),
        (2.4, 0.04, 0.08),
        "SLIDE",
    ));

    // Grapple gap walls and an overhead beam that is an obvious anchor.
    solids.push(solid(
        (-5.4, 0.0, 246.0),
        (-4.7, 8.0, 278.0),
        SurfaceMaterial::Steel,
    ));
    solids.push(solid(
        (4.7, 0.0, 246.0),
        (5.4, 8.0, 278.0),
        SurfaceMaterial::Steel,
    ));
    solids.push(solid(
        (-1.2, 6.2, 256.0),
        (1.2, 7.05, 266.0),
        SurfaceMaterial::Steel,
    ));
    props.push(prop(
        PropKind::LightStrip,
        (0.0, 6.55, 261.0),
        (2.2, 0.08, 8.0),
        "GRAPPLE",
    ));

    // Mantle steps across the full lane so the line has to vault.
    solids.push(solid(
        (-3.2, 0.0, 286.0),
        (3.2, 0.84, 288.2),
        SurfaceMaterial::Steel,
    ));
    solids.push(solid(
        (-3.2, 0.0, 298.0),
        (3.2, 1.68, 300.1),
        SurfaceMaterial::Steel,
    ));
    solids.push(solid(
        (-3.2, 0.0, 310.0),
        (3.2, 0.9, 312.0),
        SurfaceMaterial::Steel,
    ));

    // Cyan guide strips down the lane.
    let mut z = 30.0;
    while z < 340.0 {
        props.push(prop(
            PropKind::LightStrip,
            (0.0, 0.03, z),
            (0.16, 0.015, 4.0),
            "",
        ));
        z += 18.0;
    }

    // Practice targets. They never tax the gauntlet clock.
    for (index, x) in [-20.6_f32, -16.4, -12.2].into_iter().enumerate() {
        targets.push(silhouette(
            format!("range_{}", index + 1),
            TargetKind::Static,
            (x, 0.0, -23.2),
            false,
            8.0,
            0.0,
            2.5,
        ));
    }

    // Course targets. Eight required silhouettes plus two ambush pop-ups.
    for (index, (x, z)) in [
        (1.35, 42.0),
        (-1.4, 68.0),
        (0.8, 92.0),
        (2.2, 124.0),
        (-1.6, 188.0),
        (1.2, 236.0),
        (0.0, 292.0),
        (-1.1, 332.0),
    ]
    .into_iter()
    .enumerate()
    {
        targets.push(silhouette(
            format!("course_{}", index + 1),
            TargetKind::Static,
            (x, 0.0, z),
            true,
            0.0,
            0.0,
            0.0,
        ));
    }
    // The wall-run pop-up sits on the floor center. Runners on the blades
    // stay outside its arming radius. The ground line trips it.
    targets.push(silhouette(
        "ambush_canyon".into(),
        TargetKind::Popup,
        (0.0, 0.0, 136.0),
        false,
        2.05,
        8.0,
        0.0,
    ));
    targets.push(silhouette(
        "ambush_finish".into(),
        TargetKind::Popup,
        (1.4, 0.0, 324.0),
        false,
        6.5,
        9.0,
        0.0,
    ));

    // Fix the two targets that live down in the valley: course_5 at z=188 is
    // on the downhill ramp, and the builder assumed floor y=0. Override by
    // rewriting that target's height from the slope.
    if let Some(target) = targets.iter_mut().find(|target| target.id == "course_5") {
        let y = slope_height(188.0, 167.55, 198.2, 0.0, -4.0);
        shift_target(target, y);
    }
    // Adjusts the height of course_6 due to its location on a slope.
    if let Some(target) = targets.iter_mut().find(|target| target.id == "course_6") {
        let y = slope_height(236.0, 214.0, 244.0, -4.0, 0.0);
        shift_target(target, y);
    }

    MapDef {
        id: "training_facility".into(),
        display_name: "Training Facility".into(),
        spawn: Vec3::new(0.0, 0.05, 6.0),
        spawn_yaw: 0.0,
        gate_spawn: Vec3::new(0.0, 0.05, 21.4),
        gate_yaw: 0.0,
        solids,
        slopes: vec![
            SlopeDef {
                x_min: -3.4,
                x_max: 3.4,
                z_min: 167.55,
                z_max: 198.2,
                y_at_z_min: 0.0,
                y_at_z_max: -4.0,
            },
            SlopeDef {
                x_min: -3.4,
                x_max: 3.4,
                z_min: 214.0,
                z_max: 244.0,
                y_at_z_min: -4.0,
                y_at_z_max: 0.0,
            },
        ],
        targets,
        pitfalls: vec![Aabb::new(
            Vec3::new(-6.0, -12.0, 250.2),
            Vec3::new(6.0, 1.2, 273.6),
        )],
        checkpoints: vec![
            checkpoint("split_canyon", 100.0, 104.0),
            checkpoint("split_slide", 160.0, 165.0),
            checkpoint("split_gap", 242.0, 246.2),
            checkpoint("split_vault", 278.0, 281.0),
            checkpoint("split_final", 318.0, 320.5),
        ],
        launch_gate: Aabb::new(Vec3::new(-1.7, 0.0, 19.3), Vec3::new(1.7, 3.2, 20.6)),
        finish: Aabb::new(Vec3::new(-3.0, 0.0, 346.0), Vec3::new(3.0, 3.5, 352.0)),
        props,
    }
}

/// Calculates the height on a linear slope given z-coordinate.
fn slope_height(z: f32, z0: f32, z1: f32, y0: f32, y1: f32) -> f32 {
    let t = ((z - z0) / (z1 - z0)).clamp(0.0, 1.0);
    y0 + (y1 - y0) * t
}

/// Shifts the target's position vertically by a specified floor height.
fn shift_target(target: &mut TargetDef, floor_y: f32) {
    target.body_min.y += floor_y;
    target.body_max.y += floor_y;
    target.head_min.y += floor_y;
    target.head_max.y += floor_y;
}

/// Creates a checkpoint definition with specific dimensions and spawn point.
fn checkpoint(id: &str, z: f32, spawn_z: f32) -> CheckpointDef {
    CheckpointDef {
        id: id.into(),
        min: Vec3::new(-4.0, -6.0, z),
        max: Vec3::new(4.0, 4.0, z + 1.4),
        spawn: Vec3::new(0.0, 0.05, spawn_z),
    }
}

/// Adds boundary walls around the course area.
fn add_bounds(solids: &mut Vec<SolidDef>, z0: f32, z1: f32, x: f32, height: f32) {
    solids.push(solid(
        (-x - 0.35, 0.0, z0),
        (-x, height, z1),
        SurfaceMaterial::Concrete,
    ));
    solids.push(solid(
        (x, 0.0, z0),
        (x + 0.35, height, z1),
        SurfaceMaterial::Concrete,
    ));
}

/// Creates a solid object definition from minimum and maximum coordinates and material.
fn solid(min: (f32, f32, f32), max: (f32, f32, f32), material: SurfaceMaterial) -> SolidDef {
    SolidDef {
        min: Vec3::new(min.0, min.1, min.2),
        max: Vec3::new(max.0, max.1, max.2),
        material,
    }
}

/// Creates a prop definition with kind, position, size, label, and default yaw.
fn prop(kind: PropKind, position: (f32, f32, f32), size: (f32, f32, f32), label: &str) -> PropDef {
    PropDef {
        kind,
        position: Vec3::new(position.0, position.1, position.2),
        size: Vec3::new(size.0, size.1, size.2),
        label: label.into(),
        yaw: 0.0,
    }
}

/// A humanoid hologram: armored torso plus a head box.
fn silhouette(
    id: String,
    kind: TargetKind,
    feet: (f32, f32, f32),
    required: bool,
    trigger_radius: f32,
    trigger_speed: f32,
    respawn_seconds: f32,
) -> TargetDef {
    // Destructures feet tuple into x, y, z coordinates.
    let (x, y, z) = feet;
    TargetDef {
        id,
        kind,
        body_min: Vec3::new(x - 0.28, y + 0.72, z - 0.16),
        body_max: Vec3::new(x + 0.28, y + 1.48, z + 0.16),
        head_min: Vec3::new(x - 0.14, y + 1.52, z - 0.12),
        head_max: Vec3::new(x + 0.14, y + 1.84, z + 0.12),
        hp: 40.0,
        required,
        trigger_radius,
        trigger_speed,
        respawn_seconds,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn facility_is_a_short_multiroute_gauntlet() {
        // Loads the training facility map configuration.
        let map = training_facility();
        assert_eq!(map.id, "training_facility");
        assert!(map.display_name.contains("Training"));
        assert!(map.solids.len() > 16);
        assert_eq!(map.slopes.len(), 2);
        assert!(map.slopes[0].y_at_z_max < map.slopes[0].y_at_z_min);
        let required = map.targets.iter().filter(|target| target.required).count();
        assert_eq!(required, 8);
        let popups = map
            .targets
            .iter()
            .filter(|target| target.kind == TargetKind::Popup)
            .count();
        assert_eq!(popups, 2);
        assert!(!map.pitfalls.is_empty());
        assert!(map.finish.min.z > map.launch_gate.max.z);
        let course_len = map.finish.min.z - map.launch_gate.min.z;
        // ~25s at a fast 13 m/s, ~40s at a careful 8 m/s, before penalties.
        assert!(course_len > 300.0 && course_len < 360.0, "{course_len}");
        assert!(map.props.iter().any(|prop| prop.label.contains("GUNSMITH")));
        assert!(map.props.iter().any(|prop| prop.label.contains("ARMOR")));
        assert!(map
            .props
            .iter()
            .any(|prop| prop.label.contains("LEADERBOARD")));
        let text = format!(
            "{} {}",
            map.display_name,
            map.props
                .iter()
                .map(|prop| prop.label.as_str())
                .collect::<Vec<_>>()
                .join(" ")
        );
        assert!(!text.contains('\u{2014}'));
        assert!(!text.contains('\u{2013}'));
    }

    #[test]
    fn shipped_map_file_parses() {
        let path = std::path::Path::new(env!("CARGO_MANIFEST_DIR"))
            .join("../../assets/data/maps/training_facility.ron");
        let text = std::fs::read_to_string(&path)
            .unwrap_or_else(|err| panic!("{}: {err}", path.display()));
        let map = load_map_ron(&text).expect("shipped map");
        assert_eq!(map.id, training_facility().id);
        assert_eq!(map.targets.len(), training_facility().targets.len());
        assert_eq!(map.slopes.len(), 2);
        assert!(!text.contains('\u{2014}'));
    }

    #[test]
    fn map_ron_roundtrip() {
        let map = training_facility();
        let text = ron::ser::to_string(&map).expect("serialize");
        let parsed = load_map_ron(&text).expect("parse");
        assert_eq!(parsed.id, map.id);
        assert_eq!(parsed.targets.len(), map.targets.len());
        assert_eq!(parsed.solids.len(), map.solids.len());
    }
}
