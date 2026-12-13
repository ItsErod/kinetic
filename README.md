# KINETIC 0.1.0

KINETIC is a grounded near-future sci-fi military parkour arcade shooter. This demo drops you straight into a daytime concrete and steel training facility. There is no menu wall. Warm up on the range, then run the gauntlet.

The feel to chase is Titanfall 2 and Ghostrunner: fast sprint speed, committed air movement, wall runs that hold and then dip, slides that kick harder downhill, and a hybrid grapple. v0.1.0 is a single-player sandbox. Arena PvP, the wrist tablet, the gunsmith, and the online board are the v0.2.0 surface.

## Architecture

The repo is a Cargo workspace so the simulation can move to a server without dragging a renderer along.

| Crate | Role |
| --- | --- |
| `kinetic-sim` | Fixed 128 Hz movement, parkour, hitscan and grenades, gauntlet clock, personal-best ghost. No rendering crates. |
| `kinetic-protocol` | RON and JSON schemas for weapons, maps, ghosts, settings, and the future client/server messages. |
| `kinetic-client` | Bevy 0.20 client. PBR facility, procedural viewmodels, synthesized audio, HUD. Binary name: `kinetic`. |
| `kinetic-server` | Headless scaffold that boots the same sim. Social hub and Arena PvP (TDM, CTF, Hardpoint) land on this crate in v0.2.0. |

Weapons and the facility map are data. Edit the RON files under `assets/data/` and restart, or edit a weapon file while the game is running. Weapon stats reload on their own. A bad file falls back to the builtin set and the game stays up.

Personal bests and settings are written to a `saves/` directory next to `kinetic.exe` when you run the packaged build, or to `./saves` when you `cargo run` from the repo root.

## Controls

| Input | Action |
| --- | --- |
| Mouse | Look |
| W A S D | Move (sprint is the default speed) |
| Alt | Walk, for the firing range |
| Space (hold) | Jump, wall run, wall kick |
| Ctrl | Slide |
| F (tap) | Grapple zip |
| F (hold) | Grapple pendulum, release to slingshot |
| Left mouse | Fire |
| Right mouse | Aim |
| Q | Reload (full reload while parkouring) |
| 1 2 3 4 | SMG, carbine, pistol, impulse grenade |
| R | Instant gauntlet restart, no load |
| V | Toggle the speedometer |
| F3 | Toggle FPS, frame time, and speedrun telemetry |
| F6 | Cycle mantle mode and save it |
| Esc | Release the mouse. Click to capture it again. |

Wall running starts when you hold jump in the air beside a wall. The camera rolls away from the surface, altitude holds, then the run dips off. A jump during the run kicks you forward and outward. You cannot grab that same wall again until you take another wall or the lockout expires.

Slides get a speed burst on entry and extra acceleration on a downward ramp. Hipfire spread drops to zero while you wall run or slide.

Mantle mode defaults to `auto_vault_low_tap_high`: low lips vault on contact, chest-high ledges need a jump tap. `full_auto` vaults every legal ledge. `tap_jump_only` waits for jump. The value lives in `saves/settings.ron` under `mantle_mode`.

Low ledges in the hub and on the gauntlet are the auto vault. The taller block needs the tap.

The grapple attaches to any solid face in range. A tap zips you at the anchor. Holding past a short window turns the line into a pendulum. Releasing multiplies the swing.

The impulse grenade is a physical projectile. If it detonates near you, the blast adds to your momentum. That is the grenade boost.

Missed course targets add 2.0 seconds at the finish. Pop-up ambushes only count after they arm, so the canyon floor line and the wall-run line are both valid. Practice dummies on the range never touch the clock. Pitfalls put you back on the last checkpoint with the timer still running. There is no return fire.

Your personal best is a cyan ghost. The split timer at the top shows green when you are ahead of that ghost and red when you are behind.

## Weapons

All four ship as RON under `assets/data/weapons/`:

1. Tactical SMG, automatic hitscan, high rate of fire.
2. Service Carbine, automatic hitscan.
3. Tactical Pistol, semi-auto hitscan, fastest swap.
4. Impulse Grenade, fused projectile with an explosion impulse.

Each viewmodel has optic, muzzle, underbarrel, and magazine sockets, plus a `camo` material name (`field_gray`, `night_ops`, `sand`, `amber_hex`). Set `suppressed: true` on a hitscan weapon to play the suppressed shot layer. The gunsmith that swaps those parts live is v0.2.0. Ammo is a diegetic pair of digits on the weapon.

The facility map is `assets/data/maps/training_facility.ron`. It overrides the builtin layout when it parses. The course is a one-way run of roughly 330 meters: lane targets, a wall-run canyon, a slide tunnel, a grapple gap, mantle steps, and a finish. A fast clean run sits near 25 seconds. A careful one sits near 40 before miss penalties.

Stations in the hub are physical and labeled: firing range (recoil wall and a 1 second DPS readout), parkour bay, gauntlet launch gate, gunsmith bench, armor locker, and the leaderboard wall. The last three wait for v0.2.0.

## Audio and presentation

There is no music. Gunshots, the suppressed variant, hit markers, headshot dinks, target shatter, footsteps, wall-run scrape, slide, grapple, reload clicks, bolt, brass, and the grenade blast are synthesized at startup into WAV buffers. Nothing in `assets/` is required for sound.

The world camera uses PBR lighting, daylight, fog, and a little bloom on the holographic accents. The viewmodel is a second camera so the gun does not clip the world. Weapon motion is procedural: spring sway behind the mouse, a figure-eight bob, a recoil kick that recovers instead of looping, ADS with a slight breathing drift, and a canted hold when you fire during a slide. High speed opens the field of view and streaks a few speed lines.

F3 shows FPS, frame time in milliseconds, speed, position, locomotion, and the mantle mode. The speedometer and velocity bar default to on.

## Run it on Windows

The intended GPU is an RTX 5080. The client uses Bevy's wgpu renderer, which selects DirectX 12 on Windows. Current NVIDIA drivers are what you want.

From a GitHub Release (tags `v*`):

1. Download `kinetic-0.1.0-windows-x86_64.zip`.
2. Unzip it.
3. Run `kinetic.exe` from that folder so it can see `assets/` and write `saves/`.

From source, with Rust 1.100.1 or newer (the repo pins the toolchain):

```text
cargo run -p kinetic-client --release
```

Run that from the repository root. A debug build is fine for poking at movement:

```text
cargo run -p kinetic-client
```

The headless server scaffold:

```text
cargo run -p kinetic-server
```

## Verification

```text
cargo test --workspace
cargo check --workspace
```

Both are expected to finish with no warnings and no errors. The sim tests cover wall-run hold and dip, wall-kick alternation, downhill slide versus flat bleed, grapple zip plus pendulum slingshot, grenade boost, the +2.0 second miss penalty, personal-best ghost record and playback, reload not taxing momentum, laser hipfire on a wall run, and mantle modes.

Continuous integration (`.github/workflows/release.yml`) runs those checks on Ubuntu and, on every push and pull request, builds `kinetic.exe` on Windows x86_64. The zip artifact contains the exe, `assets/`, and this README. Pushing a `v*` tag publishes that zip to GitHub Releases.

## v0.2.0, not in this build

- Wrist-mounted tablet for the full settings and graphics preset UI
- Gunsmith with nanobot live assembly on the existing sockets
- `api.kinetic.erod.dev` leaderboard (Cloudflare Worker and D1)
- Social hub matchmaking and Arena PvP: TDM, CTF, Hardpoint
- Ranked gauntlet circuits and custom map loading beyond the RON override

## License

Source in this repository is MIT OR Apache-2.0. Weapon meshes are procedural and original. Audio is synthesized in process.
