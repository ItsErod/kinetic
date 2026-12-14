# Design specs

Sources: /workspace/kinetic-handoff on the KINETIC bot's box (VISUAL_AND_RENDER_SPEC.md, DESIGN_ANSWERS.md,
STORY_BIBLE.md, HANDOFF_SPEC.md). This page is the short version every agent needs.

## Pitch

Grounded near-future sci-fi military parkour arena shooter. Blade Runner 2049 meets Titanfall, in a
battle-tested military training facility (an abandoned base two rival corps fight over). Red team: Kestrel
Tactical (mercenary, profit driven). Blue team: Bastion Security (defensive, fortress mindset). Full story is canon (see lore/); v0.2.0 ships tablet logs and codex. No music for now. Target: Windows, RTX 5080 first; minimum spec GTX 1660 / RX 580 at 90 fps on low.

## Look

- Realistic models and materials with clean readable forms and medium battle wear (scorch, chipped paint, debris near breaches;
  round 9, Dec 14 2026), with real PBR materials, global illumination, soft
  shadows, reflection probes, restrained fog and glow. The PSX and low poly look is removed (Ethan, Dec 13, 10:20 PM).
- Default mood: grim hazy overcast daytime with grey and dull amber haze and damp concrete, lit by practical industrial lights and the red and blue team lights (no neon, Dec 14).
- Red team lighting on the west side (negative X), blue team lighting on the east side (positive X).
- High-contrast emissive red vs blue on characters (visor, shoulder and chest strips, rim light) so friend and enemy
  read instantly at speed. Facility concrete and steel stay mid-low neutral values so team lights and targets pop.
- Every light has a physical fixture. No emissive strips on walls; climbable edges get subtle dull amber edge paint (round 9).
- Tone mapping AgX or ACES filmic, selective bloom, no forced motion blur or chromatic aberration.
- There is no PSX look and no F7 toggle any more (removed, see 05-decisions.md).
- Team colors are PENDING Ethan's pick (round 8, Dec 14 2026). Set A #E3262E / #2E7DFF (specs, duet_materials.gd) versus Set B #ff2a3a / #2a7bff
  (code: team_manager.gd, soldier_team_fx.gd, viewmodel_arms.gd, team_light_rig.gd). The next build shows both side by side in the ready room
  (job a02, briefs/a02_team_color_sidebyside.md: lights in fixtures, tablet swatch, player swatch, paired screenshots). Neither is canon yet;
  after the pick, job a05 moves every team color to one palette file and removes the comparison.

## Movement (Titanfall pace, confirmed Dec 14 2026)

- First person. v0.2.0 moves: sprint, slide, wall run, vault, mantle, wall climb, ledge hang (auto grab, shimmy, one-handed
  shooting). Shooting is allowed while vaulting (round 9). Later: wall kick jump, ziplines, power slide on ramps. The grapple is the
  first gadget in v0.2.x (round 9); NO double jump (Ethan, Dec 14 2026, 12:59 PM; removed from the gadget pool).
- Wall run is timed: holds altitude, then dips off (WALL_RUN_HOLD 0.62 s, WALL_RUN_MAX 1.7 s), camera roll 12 degrees.
- Momentum carries and builds as moves chain, soft cap 17 m/s. Bhop and slide hop allowed. Coyote time and jump buffer 0.1 s.
- Key numbers (all in scripts/tuning.gd, units meters and seconds): gravity 32, sprint 9.4 now with a 10.8 target (Titanfall pace, round 8), walk 4.6, jump 7.8,
  wall run min speed 6.4, slide burst 5.8. Never hardcode these in feature scripts.
- Camera: base FOV 90 to 100 with velocity FOV kick, wall run roll, slide drop, vault dip.
- Fall damage only on extreme heights. Regenerating health. Medium time to kill (Titanfall or Apex).

## Guns

- First playable: one carbine, hitscan, procedural recoil, range targets.
- v0.2.0 weapons (round 8, Dec 14 2026): carbine (M4 STANAG curved 30-round mag), sidearm (RMR-style red dot at the rear of the
  slide, low co-witness front sight), combat knife, SMG. No grenade in v0.2.0.
- v0.2.0 gunsmith (round 9): optics, muzzle and magazine.
- Light random recoil, non-looped procedural camera impulse. ADS plus usable hipfire. Small headshot multiplier.
- Hitscan for close range guns; projectiles with travel and drop for snipers and marksman rifles.
- Early access classes: assault rifles, SMGs, shotguns, snipers and marksman rifles. Every weapon gets an alt-fire.
- Loadout: four slots, primary, sidearm, blade, tactical (Ethan, 2026-12-13 10:00 PM ET). The blade is its own slot. Quick melee on any weapon. Fast functional reloads plus an inspect key (T).
- Hit feedback: hitmarkers, distinct hit sounds, headshot ding, kill confirm sound. Design says no damage numbers
  in normal play (the floating damage numbers part is a debug or range option).
- Gun audio realistic with room reverb.

## HUD

- Diegetic first (Ethan, Dec 13 2026, 10:55 PM): ammo counter on the gun, health and minimap on the forearm tablet, plus thin
  angular panels for speed, the wallrun meter and the compass in the lower right. The visor HUD is retired.

## Wrist tablet

- Opens on Tab. The arm raises a rugged wrist device; its UI is tinted to the local player's team color (no cyan, no glow).
- Fills about 75 to 80 percent of the screen, with a slight background blur and a camera dip.
- The game keeps running (no pause in any mode). Tablet up blocks shooting. Tabs across the top.
- All menus live on the tablet: main menu at boot, loadout and gunsmith, stats, map, settings, customization.

## v0.2.0 features

Tag gate (round 8, Dec 14 2026): items 1 to 3 all work end to end.

1. Diegetic wrist tablet (above).
2. Nanobot live assembly: a particle swarm of grey nanites converges and hardens into solid (round 9), team color tint as the main saturated color (plus small team colored armor accents on soldiers, Ethan, Dec 14 2026, 12:59 PM ET). Used for weapon and armor swaps and for spawns.
3. Gunsmith: optics, muzzle and magazine (round 9).
4. Leaderboard: mock only until Steam login (round 10); api.kinetic.erod.dev stays a mock.
5. Story: tablet logs and codex (round 10).
6. Animation: first person arms and body plus third person locomotion for bots (round 10).

## Modes (later)

TDM first: 6v6 on map 01 (Barracks and Assembly wing), the player plus 11 medium bots, 10 minutes, 3 s respawn (rounds 8 and 10).
Solo mode: the v0.1.0 gauntlet rebuilt in Godot (PB ghost, splits, +2 s per miss; round 9). Later: time trials, ghost races, live
races. Hub: the concept rooms (common hangar, lounge, armory, briefing room, shooting range; round 8). Authoritative dedicated server at 128 Hz later.
