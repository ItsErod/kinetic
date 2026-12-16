//! Deterministic coverage for the parkour and gauntlet rules.

use glam::Vec3;
use kinetic_protocol::{
    builtin_weapons, Aabb, CheckpointDef, MantleMode, MapDef, PropDef, SlopeDef, SolidDef,
    SurfaceMaterial, TargetDef, TargetKind, Vec3 as V,
};

use crate::{Locomotion, PlayerInput, Simulation, DT};

/// Creates a new vector with the given x, y, z components.
fn v(x: f32, y: f32, z: f32) -> V {
    V::new(x, y, z)
}

/// Returns an empty MapDef with default settings.
fn empty_map() -> MapDef {
    MapDef {
        id: "test".into(),
        display_name: "Test".into(),
        spawn: v(0.0, 0.05, 0.0),
        spawn_yaw: 0.0,
        gate_spawn: v(0.0, 0.05, 0.0),
        gate_yaw: 0.0,
        solids: Vec::new(),
        slopes: Vec::new(),
        targets: Vec::new(),
        pitfalls: Vec::new(),
        checkpoints: Vec::new(),
        launch_gate: Aabb::new(v(0.0, -10.0, -10.0), v(0.1, -9.0, -9.0)),
        finish: Aabb::new(v(0.0, -10.0, -10.0), v(0.1, -9.0, -9.0)),
        props: Vec::<PropDef>::new(),
    }
}

/// Creates a SolidDef with specified min and max coordinates and concrete material.
fn solid(min: (f32, f32, f32), max: (f32, f32, f32)) -> SolidDef {
    SolidDef {
        min: v(min.0, min.1, min.2),
        max: v(max.0, max.1, max.2),
        material: SurfaceMaterial::Concrete,
    }
}

/// Converts seconds to ticks based on DT.
fn ticks(seconds: f32) -> usize {
    (seconds / DT).round() as usize
}

/// Initializes a Simulation with the provided map and default weapons.
fn sim_of(map: MapDef) -> Simulation {
    Simulation::new(map, builtin_weapons(), MantleMode::AutoVaultLowTapHigh)
}

/// Holds jump input with a specific yaw.
fn hold_jump(yaw: f32) -> PlayerInput {
    PlayerInput {
        jump: true,
        yaw,
        ..PlayerInput::default()
    }
}

#[test]
fn wall_run_holds_then_dips() {
    let mut map = empty_map();
    map.solids.push(solid((1.0, 0.0, -8.0), (1.8, 14.0, 50.0)));
    let mut sim = sim_of(map);
    sim.player.pos = Vec3::new(0.55, 5.0, 0.0);
    sim.player.vel = Vec3::new(0.0, 0.0, 13.0);
    sim.player.grounded = false;
    // Makes sure the player is not grounded initially.
    let input = hold_jump(0.0);

    for _ in 0..ticks(0.35) {
        sim.tick(&input);
    }
    assert!(
        sim.is_wall_running(),
        "expected a wall run, state {}",
        sim.player.locomotion.label()
    );
    assert!(
        sim.player.pos.y > 4.55,
        "altitude should hold during the first phase, y={}",
        sim.player.pos.y
    );
    // Stores the initial altitude during the hold phase.
    let held = sim.player.pos.y;

    for _ in 0..ticks(0.85) {
        sim.tick(&input);
    }
    assert!(
        sim.player.pos.y < held - 0.7,
        "wall run should dip after the hold, y={} held={held}",
        sim.player.pos.y
    );
}

#[test]
fn wall_kick_alternates_walls() {
    let mut map = empty_map();
    map.solids.push(solid((1.0, 0.0, -8.0), (1.8, 14.0, 60.0)));
    map.solids
        .push(solid((-1.8, 0.0, -8.0), (-1.0, 14.0, 60.0)));
    let mut sim = sim_of(map);
    sim.player.pos = Vec3::new(0.55, 5.0, 0.0);
    sim.player.vel = Vec3::new(0.0, 0.0, 13.0);
    let mut input = hold_jump(0.0);
    for _ in 0..ticks(0.25) {
        sim.tick(&input);
    }
    assert!(sim.is_wall_running(), "setup should be on wall A");
    let before = sim.horizontal_speed();
    // Stores the horizontal speed before the jump press.
    let wall_a = match sim.player.locomotion {
        Locomotion::WallRun { wall_id, .. } => wall_id,
        _ => panic!("missing wall id"),
    };

    input.jump_pressed = true;
    sim.tick(&input);
    input.jump_pressed = false;
    assert!(!sim.is_wall_running(), "kick should detach");
    assert!(
        sim.horizontal_speed() > before + 4.0,
        "kick should boost speed: before {before} after {}",
        sim.horizontal_speed()
    );

    // Back on wall A immediately: the lockout must refuse the same surface.
    sim.player.pos = Vec3::new(0.55, 5.0, sim.player.pos.z);
    sim.player.vel = Vec3::new(0.0, 0.0, 13.0);
    sim.player.locomotion = Locomotion::Air;
    sim.player.grounded = false;
    for _ in 0..ticks(0.18) {
        sim.tick(&input);
    }
    // Checks if the player can re-latch the same wall immediately.
    let relatched_a = match sim.player.locomotion {
        Locomotion::WallRun { wall_id, .. } => wall_id == wall_a,
        _ => false,
    };
    assert!(!relatched_a, "cannot immediately re-latch the kicked wall");

    // The opposite wall is legal on the next contact.
    sim.player.pos = Vec3::new(-0.55, 5.0, sim.player.pos.z);
    sim.player.vel = Vec3::new(0.0, 0.0, 13.0);
    sim.player.locomotion = Locomotion::Air;
    sim.player.grounded = false;
    for _ in 0..ticks(0.2) {
        sim.tick(&input);
    }
    match sim.player.locomotion {
        Locomotion::WallRun { wall_id, .. } => assert_ne!(wall_id, wall_a),
        other => panic!("expected the opposite wall, got {}", other.label()),
    }
}

#[test]
fn slide_accelerates_on_a_downhill_and_bleeds_on_flat() {
    let mut slope_map = empty_map();
    slope_map.slopes.push(SlopeDef {
        x_min: -6.0,
        x_max: 6.0,
        z_min: 0.0,
        z_max: 30.0,
        y_at_z_min: 8.0,
        y_at_z_max: 0.0,
    });
    // Initializes simulation with the slope map.
    let mut slope = sim_of(slope_map);
    // Calculates initial height based on the slope equation.
    let height = 8.0 + (4.0 / 30.0) * (0.0 - 8.0);
    slope.player.pos = Vec3::new(0.0, height, 4.0);
    slope.player.vel = Vec3::new(0.0, 0.0, 10.0);
    slope.player.grounded = true;
    slope.player.locomotion = Locomotion::Slide { time: 0.0 };
    let crouch = PlayerInput {
        crouch: true,
        ..PlayerInput::default()
    };
    // Stores the start horizontal speed before sliding.
    let start = slope.horizontal_speed();
    for _ in 0..ticks(0.5) {
        slope.tick(&crouch);
    }
    let slope_speed = slope.horizontal_speed();
    assert!(
        slope_speed > start + 2.0,
        "downhill slide should gain speed: {start} -> {slope_speed}"
    );

    // Creates a flat surface for the second part of the slide test.
    let mut flat_map = empty_map();
    flat_map
        .solids
        .push(solid((-8.0, -1.0, -8.0), (8.0, 0.0, 40.0)));
    let mut flat = sim_of(flat_map);
    flat.player.pos = Vec3::new(0.0, 0.02, 0.0);
    flat.player.vel = Vec3::new(0.0, 0.0, 10.0);
    flat.player.grounded = true;
    flat.player.locomotion = Locomotion::Slide { time: 0.0 };
    for _ in 0..ticks(0.5) {
        flat.tick(&crouch);
    }
    let flat_speed = flat.horizontal_speed();
    assert!(
        flat_speed < 10.0,
        "flat slide should bleed speed, got {flat_speed}"
    );
    assert!(slope_speed > flat_speed + 4.0);
}

#[test]
fn grapple_tap_zips_and_hold_swings_then_slingshots() {
    let mut map = empty_map();
    map.solids.push(solid((-1.5, 0.5, 15.5), (1.5, 3.5, 16.4)));
    let mut sim = sim_of(map);
    sim.player.pos = Vec3::new(0.0, 0.9, 0.0);
    sim.player.yaw = 0.0;
    sim.player.pitch = 0.0;

    let mut press = PlayerInput {
        grapple: true,
        grapple_pressed: true,
        ..PlayerInput::default()
    };
    sim.tick(&press);
    press.grapple_pressed = false;
    press.grapple = false;
    press.grapple_released = true;
    sim.tick(&press);
    press.grapple_released = false;
    assert!(
        matches!(sim.player.locomotion, Locomotion::GrappleZip { .. }),
        "a short tap should zip, got {}",
        sim.player.locomotion.label()
    );
    for _ in 0..ticks(0.22) {
        sim.tick(&press);
    }
    assert!(
        sim.player.pos.z > 5.0,
        "zip should cover ground quickly, z={}",
        sim.player.pos.z
    );

    // Pendulum: a rope to an anchor above and behind the offset.
    let mut map = empty_map();
    map.solids.push(solid((-0.6, 9.4, -0.6), (0.6, 10.8, 0.6)));
    let mut swing = sim_of(map);
    // Eye sits near y=10.7 when feet are at 9.15. Look back at the anchor.
    swing.player.pos = Vec3::new(0.0, 9.15, 6.0);
    swing.player.vel = Vec3::ZERO;
    swing.player.yaw = std::f32::consts::PI;
    swing.player.pitch = -0.09;
    let mut hold = PlayerInput {
        grapple: true,
        grapple_pressed: true,
        yaw: swing.player.yaw,
        pitch: swing.player.pitch,
        ..PlayerInput::default()
    };
    swing.tick(&hold);
    hold.grapple_pressed = false;
    for _ in 0..ticks(0.2) {
        swing.tick(&hold);
    }
    assert!(
        matches!(swing.player.locomotion, Locomotion::GrapplePendulum { .. }),
        "holding past the tap window should pendulum, got {}",
        swing.player.locomotion.label()
    );
    for _ in 0..ticks(0.55) {
        swing.tick(&hold);
    }
    let before = swing.player.vel.length();
    assert!(
        before > 4.0,
        "the swing should pick up speed, speed={before}"
    );
    hold.grapple = false;
    hold.grapple_released = true;
    swing.tick(&hold);
    assert!(
        swing.player.vel.length() > before * 1.15,
        "release should slingshot: before {before} after {}",
        swing.player.vel.length()
    );
    assert!(!matches!(
        swing.player.locomotion,
        Locomotion::GrapplePendulum { .. }
    ));
}

#[test]
fn grenade_explosion_boosts_the_thrower() {
    let mut map = empty_map();
    map.solids.push(solid((-6.0, -1.0, -6.0), (6.0, 0.0, 6.0)));
    // Initializes the simulation environment with the given map.
    let mut sim = sim_of(map);
    sim.player.pos = Vec3::new(0.0, 0.02, 0.0);
    sim.player.grounded = true;
    sim.player.pitch = -1.25;
    sim.tick(&PlayerInput {
        pitch: -1.25,
        weapon_slot: Some(3),
        ..PlayerInput::default()
    });
    let idle = PlayerInput {
        pitch: -1.25,
        ..PlayerInput::default()
    };
    // Loops for a short duration (0.4 seconds) with idle input.
    for _ in 0..ticks(0.4) {
        sim.tick(&idle);
    }
    sim.tick(&PlayerInput {
        fire_pressed: true,
        pitch: -1.25,
        ..PlayerInput::default()
    });
    // Flag to check if the player has been boosted by the grenade.
    let mut boosted = false;
    for _ in 0..ticks(1.6) {
        sim.tick(&idle);
        // Checks if the player's vertical position or velocity exceeds certain thresholds.
        if sim.player.pos.y > 0.6 || sim.player.vel.y > 4.0 {
            boosted = true;
            break;
        }
    }
    assert!(
        boosted,
        "impulse grenade should boost the thrower, y={} vy={}",
        sim.player.pos.y, sim.player.vel.y
    );
}

#[test]
fn missed_target_adds_two_seconds_and_a_hit_does_not() {
    // Creates a map definition for scoring tests.
    let map = score_map();
    let mut missed = sim_of(map.clone());
    start_and_finish(&mut missed, false);
    assert_eq!(missed.gauntlet.missed, 1);
    assert!((missed.gauntlet.penalties - 2.0).abs() < 1.0e-4);
    let raw = missed.gauntlet.final_time - missed.gauntlet.penalties;
    assert!((missed.gauntlet.final_time - (raw + 2.0)).abs() < 1.0e-3);

    // Creates another simulation instance for hitting the target.
    let mut hit = sim_of(map);
    start_and_finish(&mut hit, true);
    assert_eq!(hit.gauntlet.missed, 0);
    assert!(hit.gauntlet.penalties.abs() < 1.0e-4);
    assert!(hit.world.targets.iter().any(|target| target.hit));
}

#[test]
fn personal_best_ghost_records_and_replays() {
    let map = score_map();
    let mut sim = sim_of(map);
    // Cross the gate, run forward so several frames exist, then finish.
    sim.player.pos = Vec3::new(0.0, 0.05, 1.2);
    sim.tick(&PlayerInput::default());
    assert!(sim.gauntlet.active);
    let input = PlayerInput {
        wish_dir: Vec3::Z,
        ..PlayerInput::default()
    };
    // Simulates running forward for 0.4 seconds.
    for _ in 0..ticks(0.4) {
        sim.tick(&input);
    }
    assert!(sim.recording.len() > 10, "ghost should be recording");
    let sample_index = 8;
    let frame = sim.recording[sample_index].clone();
    sim.player.pos = Vec3::new(0.0, 0.05, 7.2);
    sim.tick(&PlayerInput::default());
    assert!(sim.gauntlet.finished);
    assert!(sim.events.new_pb);
    let pb = sim.pb.clone().expect("pb stored");
    // Samples the player's state at the same time as the recorded frame.
    let sampled = pb.sample(frame.t).expect("sample");
    let error = (Vec3::from_array(sampled.position) - Vec3::from_array(frame.position)).length();
    assert!(error < 1.0e-3, "playback error {error}");

    let first = pb.final_time;
    // A second, slower finish must not replace the PB.
    sim.reset_run(true);
    for _ in 0..ticks(1.4) {
        sim.tick(&PlayerInput::default());
    }
    sim.player.pos = Vec3::new(0.0, 0.05, 7.2);
    sim.tick(&PlayerInput::default());
    assert!(!sim.events.new_pb);
    assert!((sim.pb.as_ref().unwrap().final_time - first).abs() < 1.0e-4);

    // An identical pair of sims stays bit-matched.
    let map = score_map();
    let mut a = sim_of(map.clone());
    let mut b = sim_of(map);
    let input = PlayerInput {
        wish_dir: Vec3::Z,
        yaw: 0.1,
        ..PlayerInput::default()
    };
    for _ in 0..80 {
        a.tick(&input);
        b.tick(&input);
    }
    assert_eq!(a.player.pos, b.player.pos);
    assert_eq!(a.player.vel, b.player.vel);
}

#[test]
fn reload_does_not_tax_momentum_and_wall_run_hipfire_is_exact() {
    let mut map = empty_map();
    map.solids.push(solid((1.0, 0.0, -4.0), (1.6, 10.0, 30.0)));
    let mut moving = sim_of(map.clone());
    let mut reloading = sim_of(map);
    moving.player.pos = Vec3::new(0.0, 3.0, 0.0);
    reloading.player.pos = Vec3::new(0.0, 3.0, 0.0);
    moving.player.vel = Vec3::new(0.0, 0.0, 12.0);
    reloading.player.vel = Vec3::new(0.0, 0.0, 12.0);
    reloading.guns[0].mag = 8;
    let reload = PlayerInput {
        reload_pressed: true,
        ..PlayerInput::default()
    };
    reloading.tick(&reload);
    moving.tick(&PlayerInput::default());
    assert!(reloading.events.reload_started);
    let idle = PlayerInput::default();
    for _ in 0..ticks(0.4) {
        moving.tick(&idle);
        reloading.tick(&idle);
    }
    assert!(
        (moving.horizontal_speed() - reloading.horizontal_speed()).abs() < 1.0e-3,
        "reload must not change speed"
    );

    let mut map = empty_map();
    map.solids.push(solid((1.0, 0.0, -4.0), (1.6, 10.0, 40.0)));
    map.targets.push(TargetDef {
        id: "plate".into(),
        kind: TargetKind::Static,
        body_min: v(-0.2, 4.6, 8.0),
        body_max: v(0.2, 5.4, 8.3),
        head_min: v(-0.1, 5.45, 8.05),
        head_max: v(0.1, 5.8, 8.25),
        hp: 40.0,
        required: true,
        trigger_radius: 0.0,
        trigger_speed: 0.0,
        respawn_seconds: 0.0,
    });
    let mut sim = sim_of(map);
    sim.player.pos = Vec3::new(0.55, 4.2, 0.0);
    sim.player.vel = Vec3::new(0.0, 0.0, 12.0);
    let mut input = hold_jump(0.0);
    for _ in 0..ticks(0.2) {
        sim.tick(&input);
    }
    assert!(sim.is_wall_running());
    assert!(sim.spread_degrees().abs() < 1.0e-4);
    input.fire = true;
    sim.tick(&input);
    let shot = sim.events.shots.last().expect("shot");
    let look = Vec3::new(0.0, 0.0, 1.0);
    let error = (shot.direction.normalize() - look).length();
    assert!(
        error < 1.0e-4,
        "wall-run hipfire should be laser exact, error {error}"
    );
}

#[test]
fn low_mantle_is_automatic_and_high_mantle_waits_for_jump() {
    let mut map = empty_map();
    map.solids.push(solid((-4.0, -1.0, -4.0), (4.0, 0.0, 8.0)));
    map.solids.push(solid((-1.2, 0.0, 2.0), (1.2, 0.8, 3.3)));
    let mut sim = sim_of(map);
    sim.player.pos = Vec3::new(0.0, 0.02, 0.4);
    sim.player.vel = Vec3::new(0.0, 0.0, 8.0);
    sim.player.grounded = true;
    let input = PlayerInput {
        wish_dir: Vec3::Z,
        ..PlayerInput::default()
    };
    let mut mantled = false;
    for _ in 0..ticks(1.2) {
        sim.tick(&input);
        if sim.player.pos.y > 0.7 && sim.player.pos.z > 2.0 {
            mantled = true;
            break;
        }
    }
    assert!(mantled, "low lip should auto-vault, pos={}", sim.player.pos);

    let mut map = empty_map();
    map.solids.push(solid((-4.0, -1.0, -4.0), (4.0, 0.0, 10.0)));
    map.solids.push(solid((-1.2, 0.0, 2.0), (1.2, 1.7, 3.4)));
    let mut blocked = Simulation::new(map.clone(), builtin_weapons(), MantleMode::TapJumpOnly);
    blocked.player.pos = Vec3::new(0.0, 0.02, 0.4);
    blocked.player.vel = Vec3::new(0.0, 0.0, 8.0);
    blocked.player.grounded = true;
    for _ in 0..ticks(0.8) {
        blocked.tick(&input);
    }
    assert!(
        blocked.player.pos.z < 2.15,
        "tap-only mode should not vault without jump, z={}",
        blocked.player.pos.z
    );

    let mut jumped = Simulation::new(map, builtin_weapons(), MantleMode::AutoVaultLowTapHigh);
    jumped.player.pos = Vec3::new(0.0, 0.02, 1.2);
    jumped.player.vel = Vec3::new(0.0, 0.0, 7.0);
    jumped.player.grounded = true;
    let mut press = input.clone();
    press.jump_pressed = true;
    jumped.tick(&press);
    press.jump_pressed = false;
    let mut cleared = false;
    for _ in 0..ticks(1.0) {
        jumped.tick(&press);
        if jumped.player.pos.y > 1.5 {
            cleared = true;
            break;
        }
    }
    assert!(
        cleared,
        "a jump tap should clear the high ledge, pos={}",
        jumped.player.pos
    );
}

#[test]
fn camp_furniture_blocks_walking_in_builtin_and_shipped_maps() {
    let shipped = kinetic_protocol::load_map_ron(include_str!(
        "../../../assets/data/maps/training_facility.ron"
    ))
    .expect("shipped facility");
    for map in [kinetic_protocol::training_facility(), shipped] {
        for (start, direction, face) in [
            (Vec3::new(-24.0, 0.05, 18.0), -1.0, -26.15),
            (Vec3::new(-24.0, 0.05, 10.8), -1.0, -27.0),
            (Vec3::new(24.0, 0.05, 10.8), 1.0, 27.0),
        ] {
            let mut sim = Simulation::new(map.clone(), builtin_weapons(), MantleMode::TapJumpOnly);
            sim.player.pos = start;
            let input = PlayerInput {
                wish_dir: Vec3::X * direction,
                yaw: direction * std::f32::consts::FRAC_PI_2,
                ..PlayerInput::default()
            };
            for _ in 0..ticks(2.0) {
                sim.tick(&input);
            }
            let clearance = (face - sim.player.pos.x) * direction;
            assert!(
                (crate::PLAYER_RADIUS - 0.01..crate::PLAYER_RADIUS + 0.05).contains(&clearance),
                "furniture should stop the player: {}",
                sim.player.pos
            );
            assert!(sim.player.grounded);
        }
    }
}

#[test]
fn facility_spawn_reaches_the_launch_gate() {
    let mut sim = Simulation::new(
        kinetic_protocol::training_facility(),
        builtin_weapons(),
        MantleMode::AutoVaultLowTapHigh,
    );
    let input = PlayerInput {
        wish_dir: Vec3::Z,
        ..PlayerInput::default()
    };
    for _ in 0..ticks(4.0) {
        sim.tick(&input);
        if sim.gauntlet.active {
            break;
        }
    }
    assert!(sim.player.grounded, "runner should be on the hub floor");
    assert!(
        sim.gauntlet.active,
        "running through the gate should start the clock, z={}",
        sim.player.pos.z
    );
}

/// Function to create a score map for testing.
fn score_map() -> MapDef {
    // Initializes an empty game map for configuration.
    let mut map = empty_map();
    map.solids.push(solid((-4.0, -1.0, -2.0), (4.0, 0.0, 12.0)));
    map.launch_gate = Aabb::new(v(-2.0, 0.0, 0.8), v(2.0, 2.5, 1.6));
    map.finish = Aabb::new(v(-2.0, 0.0, 6.6), v(2.0, 2.5, 7.8));
    map.spawn = v(0.0, 0.05, 0.0);
    map.targets.push(TargetDef {
        id: "only".into(),
        kind: TargetKind::Static,
        body_min: v(-0.28, 0.7, 4.2),
        body_max: v(0.28, 1.45, 4.5),
        head_min: v(-0.14, 1.5, 4.25),
        head_max: v(0.14, 1.82, 4.45),
        hp: 14.0,
        required: true,
        trigger_radius: 0.0,
        trigger_speed: 0.0,
        respawn_seconds: 0.0,
    });
    map.checkpoints.push(CheckpointDef {
        id: "mid".into(),
        min: v(-2.0, 0.0, 3.0),
        max: v(2.0, 2.0, 3.4),
        spawn: v(0.0, 0.05, 3.2),
    });
    map
}

/// Initializes the simulation and optionally shoots a projectile.
fn start_and_finish(sim: &mut Simulation, shoot: bool) {
    sim.player.pos = Vec3::new(0.0, 0.05, 1.2);
    sim.tick(&PlayerInput::default());
    assert!(sim.gauntlet.active);
    if shoot {
        sim.player.pos = Vec3::new(0.0, 0.05, 2.4);
        sim.player.pitch = -0.28;
        let shot = PlayerInput {
            fire_pressed: true,
            pitch: -0.28,
            ..PlayerInput::default()
        };
        sim.tick(&shot);
        assert!(
            sim.world.targets[0].hit,
            "expected the course target to break, hp={}",
            sim.world.targets[0].hp
        );
    }
    sim.player.pos = Vec3::new(0.0, 0.05, 7.2);
    sim.tick(&PlayerInput::default());
    assert!(sim.gauntlet.finished);
}
