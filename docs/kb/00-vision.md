# KINETIC vision (read this first)

The north star for every agent on KINETIC, written for Claude Duet first. It merges everything Ethan has decided so far
(the handoff spec, render spec, design answer rounds, story bible, model references, moodboards, and the rest of this KB)
into one place. When two sources disagree, the newest decision wins, and the older one is listed in
[Superseded decisions](#16-superseded-decisions) at the bottom.

- Written: 2026-12-13, 10:10 PM ET, by the KINETIC bot from Ethan's decisions. Updated 2026-12-14, about 10:25 AM ET, with Ethan's card rounds 8, 9 and 10 and the story canon of 10:21 AM.
- Precedence: Ethan's newest word > this doc > [04-design-specs.md](04-design-specs.md) > briefs. For dated detail, see
  [05-decisions.md](05-decisions.md). If anything here is unclear, open a file in [questions/](questions/README.md),
  pick a sensible default, note it, and keep working.
- Visual target: [concept/](concept/README.md) holds Ethan's approved concept images (arena, soldiers, tablet menu, weapons:
  approved Dec 13 2026, 10:31 PM ET, for mood and colour; realism bar raised at 10:41 PM ET) plus candidate concepts.
- Hard rules still live in [01-rules.md](01-rules.md) (no em dashes, no third-party asset files in the repo, no force-push,
  no secrets, SM-237 and DissonantVoid assets never near AI tools).

---

## 1. Pitch

KINETIC is a grounded near-future sci-fi military parkour arena shooter for Windows, built for an RTX 5080 first.
You are a contractor fighting for one of two rival private military corps, red Kestrel Tactical or blue Bastion
Security, inside Blackwater Ridge, a battle-tested military training facility under a grim, hazy overcast sky. Movement runs at
Titanfall pace: fast, readable, and all about flow and chained momentum (wall runs, slides, vaults, mantles, wall climbs, ledge hangs). Guns feel tight and
punchy, with the carbine tuned to feel like the M4 in Call of Duty. The look is Blade Runner 2049 meets Titanfall,
built with clean, realistic, medium battle-worn models under realistic lighting (grim, hazy overcast, no neon), with bold illuminated red vs
blue team lighting so friend and enemy read instantly at speed. There is no music, only tactical spatial audio. Players
customize everything: modular guns and modular soldiers that assemble live out of nanobots, all driven from a diegetic
wrist tablet. The long game is a free to play, cosmetics only live service on Steam (early access in 2027).

## 2. Pillars

1. **Flow movement.** Titanfall paced parkour is the core verb. Every system (guns, maps, bots, animation) must respect
   momentum and readability at speed.
2. **Guns that feel great.** Procedural gunplay (spring sway, non-looped recoil, camera impulse), satisfying feedback,
   fast functional reloads.
3. **Readable at speed.** High-contrast red vs blue illuminated characters on neutral, mid-low value environments.
4. **Realistic, clean look.** Realistic proportions and lighting, clean readable forms with medium battle wear, grim hazy Blade Runner 2049 overcast atmosphere, no neon.
5. **Deep customization.** Modular guns, modular soldiers, camos and team colours, nanobot live assembly.
6. **Diegetic everything.** Ammo on the weapon, health and minimap on the wrist tablet, thin angular speed panels, all menus on the wrist tablet, the game never pauses.
7. **Tactical audio, no music.** Sound is information.
8. **Fast iteration.** A fresh playable build every time Ethan checks, with what to test and an F9 feedback key.

## 3. Feel targets

### Movement (Titanfall pace, confirmed Dec 14 2026)

- Pace: Titanfall pace (Ethan, round 5, confirmed in round 8 on Dec 14 2026): sprint 10.8 m/s, momentum chain soft cap 17 m/s.
  Tuning targets: [briefs/lore-movement-gunplay.md](briefs/lore-movement-gunplay.md).
- v0.2.0 move set: **wall run, slide, vault, mantle, wall climb and ledge hang** (ledge hang with one-handed shooting, round 9, Dec 14 2026).
  Later: wall kick, ziplines. The grapple returns as the first gadget in v0.2.x (round 9).
- Wall run: hold Jump near a wall while airborne. Timed: holds altitude briefly, then dips off (Titanfall curve), camera
  roll away from the wall. Current tuning: WALL_RUN_HOLD 0.62 s, WALL_RUN_MAX 1.7 s, roll 12 degrees.
- Wall kick: strong forward and outward boost, must alternate walls.
- Slide: big initial burst plus slope boost; power slide speeds up on ramps; about 45 degree canted weapon when firing mid-slide.
- Momentum chaining: speed carries between slide, jump, wall run, vault and mantle and rises as moves chain, up to the 17 m/s soft
  cap. Bhop and slide hop are allowed (whether pure bhop keeps its own lower cap is still open).
- Air control: momentum locked, minimal mid-air steering.
- Mantle and vault: configurable in settings. Default: auto vault low obstacles, tap Jump for high ledges. Modes: full auto
  mantle and tap jump only. Fast vault over cover.
- Ledge hang (v0.2.0, round 9): auto grab, shimmy, one-handed shooting.
- Shooting while vaulting is allowed (round 9). No shooting during climbs and mantles or with the tablet up.
- Path guidance (round 9): subtle dull amber edge paint on climbable surfaces. Never red or blue, never emissive.
- Grapple hook: hybrid (tap to zip, hold to swing and slingshot), attaches to any solid surface in range, steel
  cable (no glow, no neon). In PvP it is a tactical gadget (see loadout) and the first gadget to ship, in v0.2.x (round 9).
- NO double jump (Ethan, Dec 14 2026, 12:59 PM; it is not even a gadget now). Silent movement exists only as a gadget.
- Input feel: coyote time and jump buffer (0.1 s), buffering on wall kick, slide and grapple, animation canceling where it helps.
- Camera: base FOV 90 to 100, velocity FOV kick, wall run roll, slide drop, vault dip. Visible body:
  the player sees their own arms and legs (Ethan, Dec 14 2026, 12:59 PM: the game is ALWAYS first person, the full body and legs are visible when looking down, the first person body is the real soldier mesh with the head hidden). Soldiers are light tactical runners built for parkour, not heavy armor. Animation feel: grounded and physical like Mirror's Edge, at high speed.
- Fall damage only on extreme heights. Regenerating health.
- All numbers live in godot/scripts/tuning.gd (integrator owned). Never hardcode them.

### Guns

- **v0.2.0 weapons (round 8, Dec 14 2026):** carbine (M4 STANAG curved 30-round magazine), sidearm (RMR-style red dot at the rear of
  the slide, low co-witness front sight), combat knife, and an SMG. No grenade in v0.2.0.
- The **carbine should feel like the CoD M4**: snappy, controllable, punchy audio, crisp ADS.
- Procedural motion (inspired by @ramijayd, balanced intensity): spring-damper sway behind mouse turns, figure-eight bob,
  non-looped recoil plus camera impulse, snappy ADS with subtle breathing drift, reload while parkouring without losing
  momentum, accurate hipfire while wall running or sliding.
- Light random recoil. ADS plus usable hipfire. Small headshot multiplier. Medium time to kill (Titanfall or Apex).
- Hitscan for close range guns; projectiles with travel and drop for snipers, marksman rifles, heavy sci-fi weapons and grenades.
- Every weapon gets an alt-fire. Quick melee on any weapon. Inspect on T. Execution finishers from behind with a melee hold.
  Movement melee: slide kicks and wall run dropkicks.
- Hit feedback: hitmarkers (body vs head distinct), distinct hit sounds, headshot ding, kill confirm sound. No damage
  numbers in normal play (damage numbers are a debug or range option). Kill effects subtle only.
- VFX: muzzle flash, smoke wisps, spinning brass, tracers, impact sparks, holo target shatter, speed lines.

### Bots

- Bots parkour too (wall run, slide, mantle), using the same anim state contract as the player.
- First bot match (round 8, Dec 14 2026): 6v6 team deathmatch on map 01, the player plus 11 bots. Difficulty: medium, roughly
  Titanfall grunts (round 10).
- v0.2.0 animation scope (round 10): first person arms and body plus third person locomotion for bots.
- First match is team deathmatch against bots. Later, bots fill empty match slots. Attrition mode has tactical AI grunt squads
  that move and flank.

## 4. Art and lighting direction

### The current target (Ethan, 2026-12-13, 10:01 to 10:02 PM ET, updated Dec 14 2026)

**Newest direction (Dec 14 2026):** grim, hazy Blade Runner 2049 overcast look, no neon, red and blue team light as the main saturated color (plus small team colored armor accents on soldiers, Ethan, Dec 14 2026, 12:59 PM ET), medium battle-worn wear (scorch, chipped paint, debris near breaches, round 9). The Mirror's Edge reference
below now guides clean, readable forms only.

**Realistic models in Mirror's Edge (2008) style, with realistic lighting.**
Reference video: https://www.youtube.com/watch?v=2h_XtAsm158 ("Mirror's Edge - Part 1 [Full Playthrough]").

What that means in practice:

- **Forms:** realistic proportions and real-world scale. Clean, uncluttered, readable shapes with chamfered or beveled edges
  that catch specular highlights. No chunky low poly, no PSX wobble, no cartoon proportions, no greebled noise.
- **Colour:** neutral bases (concrete greys, off whites, gunmetal, desaturated steel) with **bold accent colour** used on
  purpose. Red and blue are the team accents. Dull amber is the hazard accent; no cyan anywhere; the wrist tablet UI is tinted to the local player's team color (Dec 14, 7:49 AM). Keep large surfaces calm.
- **Materials:** physically based (metallic and roughness), real surface detail (concrete micro pitting, brushed and painted
  steel, polymer weapon bodies, glass optics) with normal and roughness maps. Wear is medium battle-worn (round 9, Dec 14 2026):
  scorch, chipped paint, scuffs, bullet scars and debris near breaches, on top of the clean readable forms.
- **Lighting:** realistic. PBR materials, global illumination with soft bounce light, real reflections (reflection probes
  plus screen-space reflections on wet floors, puddles and metal), soft shadows, ambient occlusion, volumetric fog and light
  shafts. Every light has a physical fixture. Physically based intensities with deliberate colour temperatures: cool
  overcast skylight vs warm sodium and amber practicals vs cool white fluorescent tubes (no neon, no colored holo emitters).
- **Mood:** grim hazy overcast daytime by default, the Blade Runner 2049 mood without neon (Ethan, Dec 14 2026): dusty air, brutalist concrete, stained steel, muted greys, browns and dull amber, thick grey or amber volumetric fog. Full spec: docs/kb/specs/render-photoreal-4k.md. Red team lighting on the west side (negative X), blue on the east side (positive X).
  Each map later gets lighting and weather variants.
- **Characters:** high-contrast emissive red vs blue on visors, shoulder and chest rig strips, and rim-lit armor accents.
  Team colours are PENDING (round 8, Dec 14 2026): the next build shows #E3262E / #2E7DFF (specs and concepts) side by side
  with #ff2a3a / #2a7bff (current code, team_manager.gd) and Ethan picks. Neither set is canon yet. The Remnant (later season) is white.
- **Value hierarchy:** environments stay in controlled mid-low neutral values so team lights, holo targets and pickups pop.
- **Post:** HDR, AgX or ACES filmic tone mapping with calibrated exposure, selective bloom on team lights, practical lamps and
  tracers. TAA, SMAA or MSAA options. No forced motion blur or chromatic aberration.

Godot 4.8 Forward+ toolkit for this (use what fits the frame budget): SDFGI or VoxelGI or baked LightmapGI for GI, SSIL and
SSAO, ReflectionProbe plus SSR, volumetric fog, glow, WorldEnvironment with AgX, DirectionalLight3D shadows tuned so the
viewmodel stays crisp. Expose all of it through graphics presets.

### What the Blade Runner 2049 x Titanfall side still adds

Monumental brutalist concrete, weathered steel, utilitarian military typography and facility signage,
haze and scale (no holographic or neon accents). Mirror's Edge supplies the clean forms and bold colour accents; Blade Runner supplies the atmosphere.

### Moodboards (on the KINETIC bot's box, /workspace/kinetic-moodboard/, described in words)

- **Environment and weapons board:** Blade Runner 2049 brutalist Los Angeles (huge slanted concrete monoliths dissolving
  into orange haze), the approach to the Wallace building (flat grey wasteland, fog, a lone spinner with red lights), a foggy
  secret military base (dead trees, a dark industrial silhouette in grey mist), and Titanfall 2's Gauntlet concept (warm
  sunlit concrete interior with curved walls and a glass capsule). Weapons: three sci-fi SMG concepts (Ares Typhoon, XM45,
  Keshtan): compact, chunky receivers, integrated optics and rails, dark polymer and gunmetal with small orange or yellow
  accents. Palette: warm and cool greys, near black, muted brown and khaki.
- **Red vs blue, wrist UI and identity board:** Titanfall 2 pilots (lean armored soldiers, olive and grey gear, red hoods and
  lit visor accents), a Marathon stealth runner silhouetted in blue smoke with team accents, a rugged sci-fi wrist device and a
  "time gauntlet" wrist moodboard (chunky bracer that projects a hologram), the Meridian Security Group in-world graphic kit
  (bold chevron logos, stencil "PROPERTY OF" markings, military branding on vehicles and crates), and Marathon Gaius (a
  saturated red graphic wall). Palette: stone grey, off white, near black, steel blue, deep navy, maroon red.
- These boards still guide the **mood, branding and gear design**. Their realism level is now driven by the Mirror's Edge
  reference above.

### Character and weapon references (from MODEL_REFS.md)

- Operator look: Tarkov Black Division and CoD Shadow Company style layers (helmet, gas mask, plate carrier, comms,
  layered gear), but expressed in the clean Mirror's Edge style. Those Sketchfab models are game rips: **style reference
  only, never used or shipped.**
- Third-party assets: CC0 only (round 10, Dec 14 2026), never committed to the repo. Kitbash and texture sources are listed in
  MODEL_REFS.md; only the CC0 ones may be used. The PSX packs in that file belong to a
  superseded direction.

## 5. Audio

- Pure tactical spatial soundscape. **No music** for now.
- Gun and movement sounds come first in priority.
- Sources (round 10, Dec 14 2026): CC0 libraries (Freesound CC0, Sonniss GDC packs) with a credits file. ARGUS voice: a local TTS
  voice, cold and clinical (round 10). Spec: [specs/audio.md](specs/audio.md).
- Guns: realistic, punchy, layered, with room reverb; suppressors change the sound; mechanical reload clicks, bolt rack, brass clinks.
- Movement: footsteps with surface detection (concrete, steel grate), wall run scrape, slide whoosh, grapple zip. Normal
  footstep volume (silent movement is a gadget).
- Facility reverb zones, PA announcements, training drones.
- Announcer: **ARGUS**, the base AI, a calm, cold, clinical military AI voice. Also the tutorial guide. On screen it shows as
  an audio waveform.
- Character callouts and quips. Proximity plus team voice chat later.

## 6. Game modes and progression

### Modes

- **Now:** the v0.1.0 gauntlet rebuilt in Godot as the solo mode (PB ghost, splits, +2 s per miss, round 9) and the range, then
  **team deathmatch against bots**: 6v6 on map 01, the player plus 11 medium bots (rounds 8 and 10).
- TDM rules: 10 minute matches, 3 second respawn, nanobot assembly at the spawn point.
- Planned by team size:
  - 1v1: duel (first to 5 rounds); async ghost race vs a friend's PB.
  - 2v2 and 3v3: elimination rounds, no respawns, random shared loadout each round.
  - 5v5: TDM, hardpoint, search and destroy, payload escort.
  - 6v6+: capture the flag, large TDM, domination (3 points), attrition with AI grunts.
  - FFA: classic FFA, gun game.
  - Movement only (no guns): solo time trials with leaderboards, live races up to 8, tag and infection.
- Friendly fire only in elimination and search and destroy. Leavers: no penalty, backfill.
- Third person playlist later; first person only for now.
- Onboarding: short movement tutorial course with optional advanced courses (skippable), then bot matches.

### Maps

- **Map 01: Barracks and Assembly wing** (round 8, Dec 14 2026): large, mostly indoor, overcast, battle-worn 6v6 facility. Built first,
  and the first bot match map.
- **Map 02: Rooftop Yard**: medium, built for 6v6, three lanes, a climbable construction crane, a skyline of unlit brutalist
  megastructures in the fog (no neon). No grapple in v0.2.0, so falling off is plain death.
- **Season 0 launch maps (round 10):** map 01 (Barracks and Assembly wing), the Rooftop Yard and the Kill House.
- Themes wanted: CQB kill house, rooftop yard, tall vertical tower, hangar with climbable parked mechs, flooded sublevel.
  3 to 4 maps for early access.
- Destruction: breakable glass and small props only. Interactives: jump pads, moving platforms and lifts, power switches that
  kill the lights, ziplines. Ambience: live scoreboards and rival corp propaganda on facility screens.

### Progression and business

- Player levels unlock **cosmetics only**, one per level. No gameplay unlocks.
- Battle pass: free and premium tracks, 100 tiers, passes never expire. Premium currency: Nanites (slowly earnable). Store
  has every item always available, no rotation.
- Free to play with cosmetic purchases. Steam login only. Seasons every 3 months (new map, weapons, gadget, mode, mid-season events).
- Results screen: scoreboard, XP and level bar, medals, movement stats (top speed, wall run time), weapon stats.
- Later: ranked (after EA launch), clans with tags, emotes, sprays, pings, player cards and titles, killcam, play of the
  match, replays, map editor after launch.
- Path to Steam: Steam playtests, then early access in 2027. Steam page after the first trailer.

## 7. The hub and safe zone

- The game is built around a walkable facility hub. v0.1.0: spawn into a warmup hub with a firing range, connected to a
  25 to 40 second multi-route gauntlet through a walk-through launch gate.
- **Hub build target (round 8, Dec 14 2026):** the concept hub rooms: common hangar, lounge, armory, briefing room and shooting
  range (concept/hub_*.jpg). The arcade hub pieces (jump pads, updraft fans, crumble platforms, boost rings, data shards) are not the target.
- Hub contents (v0.2.0 and on): gunsmith workbench, armor locker with a mirror station, firing range lanes with a recoil wall and
  DPS readout, a live leaderboard screen, and a parkour course. The range is **scored on fastest time**.
- Story framing (draft): the hub is your corp's forward camp outside Blackwater Ridge. Sato, a neutral, heavily cybernetic
  arms dealer, trades there.
- The wrist tablet still holds every menu, even in the hub.

## 8. Customization and loadout (a major pillar)

### Loadout

- **Four slots, in this order: primary, sidearm, blade, tactical** (Ethan, 10:00 PM ET). Quick melee also works on any weapon.
- Blades: combat knife, katana or sword, tactical axe (no energy blade).
- Throwables: frag, EMP or flashbang, smoke, throwing knife, impulse grenade (grenade jumping allowed).
- Tactical gadget pool (Titanfall style, one per loadout): grapple hook, stim speed boost, pulse scan, holo decoy, deployable
  shield, silent movement. Small killstreaks: scan drone, turret.
- Weapon classes for early access: assault rifles, SMGs, shotguns, snipers and marksman rifles. LMGs post-launch. 12 or more
  weapons long term. Mostly grounded near-future guns with a few sci-fi standouts.
- Gunsmith is usable at spawn mid-match on the tablet.

### Modular guns

- Every gun is built from **socketed parts**: receiver, barrel, stock, grip, mag, handguard, optic, muzzle, underbarrel.
  Parts snap together at named attachment points (sockets), so any compatible part swaps without new art.
- **v0.2.0 gunsmith depth (round 9, Dec 14 2026):** optics, muzzle and magazine. The other sockets come later.
- Attachment set from the spec: optics (irons, holo, red dot, 2x sci-fi), muzzle and barrel (suppressor, compensator,
  extended), underbarrel (angled grip, vertical grip, laser), mags (fast, extended).
- Finishes and skins: matte, carbon, digital, gold, military camo, foil and holographic print (no glow), animated, corp-branded faction skins.
  Charms and stickers too.

### Modular soldiers

- A **base body plus swappable armor pieces on one shared skeleton** (the same skeleton Duet animates): helmet, torso, arms,
  legs, full mix and match. Red vs blue team glow is always kept, whatever the cosmetics.
- Changed at the locker or holo mirror in the hub, or from the tablet anywhere.

### Masks and the nanobot gradient

- Textures carry a **customization mask** so camos and team colours are applied in Godot shaders without new art.
- Meshes carry a **nanobot assembly gradient** that drives the build-up order of the live assembly effect.
- The exact channel layout and export format are defined by the Blender setup in 06-blender.md (being written now). Until it
  lands, keep shader code reading masks through a small helper so the layout can change in one place.

### Nanobot live assembly

- A particle swarm of grey nanites that converges on the body or weapon and hardens into solid (round 9, Dec 14 2026; replaces the
  wireframe fill). No neon: the nanites are grey and the team color tint is the main saturated color (plus small team colored armor accents on soldiers, Ethan, Dec 14 2026, 12:59 PM ET). About 1.5 s as a starting value. Used on weapon and armor swaps, loadout changes and every
  spawn (players and bots). Story reason: the Blackwater Ridge nanobot foundry.

### How models get made

- Models are made in **Blender by Claude Code and Duet through scripts** (see 06-blender.md once it exists), in the realistic
  Mirror's Edge style above, then imported into Godot. Third-party asset files never enter the public repo (they can ship
  inside builds).

## 9. The wrist tablet

- Diegetic, rugged, arm-mounted device with a screen whose UI is tinted to the local player's team color (no cyan, no glow). Opens and closes on **Tab** (rebindable).
- The arm raises, the camera dips, and the screen fills about 75 to 80 percent of the screen, with the
  background slightly blurred.
- The game keeps running (no pause in any mode). Tablet up blocks shooting. Tabs across the top.
- Every menu lives on it: main menu at boot (the game boots to the tablet in the world, Play puts it away and you are in),
  loadout and gunsmith, customization, scoreboard (the scoreboard only lives here), stats, map, settings (graphics presets,
  DLSS or upscaling, ray tracing toggle, FOV, frame cap, vsync, keybinds, audio, accessibility).
- A loading screen shows at launch.
- HUD (Ethan, Dec 13 2026, 10:55 PM): diegetic first, ammo counter on the gun, health and minimap on the forearm tablet, plus thin
  angular panels for speed, the wallrun meter and the compass in the lower right. The visor HUD is retired. F3 telemetry overlay for debug.

## 10. Online

- v0.2.0: the leaderboard is a **mock only** until Steam login (round 10, Dec 14 2026). api.kinetic.erod.dev (Cloudflare Worker plus
  D1) stays a mock for now. The client always ships the offline mock so the game runs with no server.
- Later: authoritative dedicated server (kinetic-server role) with client prediction at 128 Hz, which can also run as a listen
  server for private matches. Quick play by mode, community server browser, private lobbies with join codes, parties.
  Regions NA East, NA West, Europe. Anti-cheat: server-side checks, player reports and replay review.
- Never put endpoints' tokens or keys in files. Pushers read them from environment variables (see 05-decisions.md).

## 11. Story (canon since Dec 14 2026, 12:30 AM ET)

- Items tagged (canon) in [lore/story-bible.md](lore/story-bible.md) are locked (05-decisions, Dec 14 12:30 AM and 10:21 AM). Proposed
  detail stays changeable.
- v0.2.0 story features (round 10): tablet logs and codex.
- Summary (story bible v2): year 2087, governments collapsed and private corps run territory.
  Blackwater Ridge was the secret training base of the fallen Northern Federal Republic. Inside is a working nanobot foundry
  from Project KINETIC (Keystone Initiative for Nanite-Engineered Tactical Infantry Cloning), which copied an elite unit,
  Task Force Halcyon. Kestrel Tactical (red, mercenary, commander Dax Renner) vs Bastion Security (blue, fortress mindset,
  commander Elias Crane). The base AI ARGUS is secretly calling back the original owners, the Remnant (white, led by the faceless
  Commander Aric Vale). Seasons: S0 Breach, S1 Foundry, S2 Sublevel, S3 Return. Tone: grim and serious.
- Delivery: environment, ARGUS, tablet logs and codex, trailers and in-match events.

## 12. Playtest and build experience

Ethan has **about 5 minutes per test**, so every build must be quick to judge.

- Version tag in a screen corner, a what's new popup, and an in-game what to test list (F1, F2), all read from build_info.json.
- **F9 feedback:** captures a screenshot plus position and game state; each one becomes a job.
- Frame time stats are uploaded to the bot site. Gate budget: 16.7 ms p95 in the scripted playtest.
- A playtest bot runs a scripted route and replays Ethan's recorded runs (F10 record, F11 replay).
- Feedback also comes through chat, voice notes and a form on the bot site.
- Performance targets: 240 fps on the RTX 5080 (Competitive preset, 2560x1440, about 4.17 ms a frame, 1 percent lows 144 or more;
  round 6), 60 to 120 fps on the Max Quality 4K preset; 90 fps on low at minimum spec
  (GTX 1660 or RX 580 class).
- Accessibility: colorblind modes for the team glow, subtitles, motion reduction, full key rebinding.

## 13. Roadmap

| Stage | Scope | Status |
| --- | --- | --- |
| v0.1.0 | Parkour (wall run, wall kick, slide, hybrid grapple, configurable mantle), procedural gunplay with SMG, carbine, pistol and impulse grenade, warmup hub plus 25 to 40 s gauntlet, holo and ambush targets (+2.0 s per miss), PB ghost, live splits with green and red delta, instant R restart, diegetic HUD plus F3 telemetry. | Built first in Bevy (frozen), now being rebuilt in Godot 4.8. Not tagged yet. |
| v0.2.0 | Wrist tablet on Tab, nanobot live assembly (particle swarm), gunsmith (optics, muzzle, magazine), weapons (carbine, sidearm, knife, SMG), gauntlet solo mode, ledge hang, graphics presets and keybinds, hub concept rooms with stations, leaderboard mock, tablet logs and codex, first person arms and body plus third person bot locomotion, loading screen at launch. **Tag gate (round 8, Dec 14 2026):** the wrist tablet, nanobot live assembly and the gunsmith all work end to end. | In progress. Dev builds are v0.2.0-dev.N on Ethan's desktop. |
| After v0.2.0 | Animations and realistic modular player models, TDM vs parkouring bots on map 01, Rooftop Yard (map 02), grapple as the first gadget (v0.2.x), more weapons and modes, online PvP, Steam playtests, early access in 2027. | Planned. |

- Releases (round 9, Dec 14 2026): one v0.2.0-preview.N GitHub release a week until v0.2.0. Every version is tagged and released
  with Windows and Mac zips. The last 3 dev builds are kept.
- Morning goals Ethan wants to see: a fun movement loop, a range that feels good, a first match against bots, and the target
  art look.

## 14. What to build next (priority order, tags P1 to P11 on the job board)

1. **P1 Animations and realistic modular player models** (Duet owns the core): the soldier on a humanoid skeleton with
   swappable armor, the AnimationTree, the Mirror's Edge first-person body, viewmodel arms and carbine anims, parkour anims,
   third person for bots, debug viewer, tests (D21 to D28, then D29 to D36). **Update these from low poly to realistic
   Mirror's Edge style:** realistic proportions, clean forms, team accent strips, and modular armor sockets.
2. **P2 Movement loop** at Titanfall pace: wall run, slide hop, mantle, vault first.
3. **P3 Range** that feels good, scored on fastest time.
4. **P4 Carbine** that feels like the CoD M4.
5. **P5 First match:** TDM against bots that parkour.
6. **P6 Look:** realistic, medium battle-worn models, grim hazy overcast day, no neon, red west and blue east.
7. **P7 Sound:** guns and movement first.
8. **P8 to P11 Tester tools:** version tag, what's new and what to test, F9 feedback, frame stats upload, playtest bot.

## 15. How the work runs now (workers and bots, Dec 14 2026)

- **Bots.** The KINETIC lead owns vision, design, decisions, story and releases. KINETIC Pipeline owns workers, queues, scripts,
  machine health, builds, rules and checks. KINETIC Art owns visuals, Blender, Kimodo animation, weapons, specs, concepts and
  modeling. Each bot owns its kb sections; everyone else sends changes to the owner.
- **Coding workers** (all on Ethan's machines or plan, the bots write briefs and review): Claude Code on the PC (hardest jobs
  only, inside the plan), Astra (Codex, heavy jobs, Claude's queue while Claude is limited, merge fixes), Claude Duet (cloud,
  Godot-only jobs from its inbox and the Duet feeder), Strata on the PC (Blender models first, then sr_* jobs when idle), the PC
  edit lane (local model, small edits, branch godot-pcedit), the M1 Pro (small scripts, 24/7) and the M5 Pro (stopped by Ethan on
  Dec 14, 10:05 AM; its open jobs moved to the M1, Duet and Claude; nothing on it restarts until he says so).
- **Merge lane.** Any worker branch may land on godot-port: the merge lane cherry-picks only godot/ files, runs the parse and
  import gate and keeps a commit only when it passes, with plain fast-forward pushes. Failing commits become mfix_ jobs; failing
  unit tests after a merge become tfix_ jobs. Details: 01-rules.md.
- **Builds.** Auto Build exports a Windows dev build after every godot-port move, then kicks the separate hidden KINETIC Mac Build
  task, which exports the same commit as a universal macOS zip with the same version name (ad-hoc signed, no Apple Developer ID).
  When builds come fast, some dev versions get no Mac zip. Downloads are on the tailnet /builds page, the real builds site;
  bots.erod.dev is only a private notice. Every tagged version ships Windows and Mac zips: one v0.2.0-preview release a week until
  v0.2.0. The M5 Desktop copy stays off while the M5 is stopped (pipeline-macos-builds.md).
- **Failures and limits.** One escalation chain (M1, then M5, then Astra, or Strata for Blender model jobs, then Duet;
  the M5 is skipped while it is stopped; escalation/README.md).
  A worker that hits a usage limit hands its queue to the others at once.
- **PC manners.** Everything on Ethan's PC runs hidden at background priority with no focus steal or mouse grab; the Godot editor is
  never opened (quiet EXE and headless only). Heavy work pauses for fullscreen apps and respects the RAM floor.
- The [job board](03-job-board.md) is the single source of what is done and who owns what. Update your rows. Plain commits only,
  one job per commit. Contested files get split, never fought over (01-rules.md).
- Tuning lives in godot/scripts/tuning.gd and godot/scripts/game/anim_tuning.gd (Duet). No third-party asset files in the repo
  (CC0 only, loaded behind ResourceLoader.exists).
- Disagree with something? Open a question file. Never silently override a decision.

## 16. Open questions

1. **Model files vs the no-model-files rule.** 01-rules.md says never create .glb, .gltf, .fbx or .blend files and D21 asks
   for a code-built soldier. The Blender pipeline makes real meshes. Where generated meshes live (repo, git-ignored folder,
   or built at export) is settled by 06-blender.md. Until then, keep code-built placeholders and a loader that prefers a
   generated model when ResourceLoader.exists says it is there.
2. **Budgets for realistic models.** Answered (round 8, Dec 14 2026): the 4K numbers in modeling-reference.md, soldier 30k to 40k
   tris, first person arms plus weapon 60k.
3. **Path guidance colour.** Answered (round 9): subtle dull amber edge paint on climbable surfaces.
4. **Clean vs battle-tested.** Answered (round 9): medium battle-worn, scorch, chipped paint and debris near breaches.
5. **The F7 PSX toggle.** Answered (Ethan, Dec 13, 10:20 PM): removed. The PSX and low poly view is gone completely, no toggle, no debug option.
6. **Story.** Answered: canon since Dec 14 2026 (section 11 and lore/).
7. **Hub vs Rooftop Yard first.** Answered (round 8): the hub concept rooms and map 01 (Barracks and Assembly wing) first, Rooftop Yard is map 02.

## 17. Superseded decisions

| Old decision | Replaced by |
| --- | --- |
| Photorealism push (realism passes on materials, lighting and models, earlier on Dec 13) | Realistic models in Mirror's Edge (2008) style with realistic lighting (10:01 to 10:02 PM). Lighting stays realistic; forms become clean and uncluttered. |
| PSX with modern lighting (6:45 PM): chunky low poly, low-res nearest-filtered textures, players go PSX too | Same as above. PSX packs in MODEL_REFS.md are no longer the target look. |
| The PSX look and F7 toggle (kept as a debug option, then "get rid of the poly view", 10:20 PM) | Removed entirely, no toggle. Job c90 deletes the post process, shader, props and the F7 action. |
| Low poly with clean modern lighting (9:30 PM brainstorm, P6 in 05-decisions.md, "low-poly" in D21 and D31) | Same as above. |
| Rust + Bevy stack, Bevy render spec details | Godot 4.8 GDScript in godot/ (Bevy frozen as reference). The render spec's intent carries over, its Bevy specifics do not. |
| Blistering speed (Titanfall 2 or Ghostrunner), then grounded Mirror's Edge top speed (round 10) | Titanfall pace: sprint 10.8 m/s, chain soft cap 17 m/s (round 5, confirmed round 8 on Dec 14 2026). |
| Minimal HUD (round 9) | Helmet visor HUD, Fallout 4 or Iron Man style (2:51 PM). Ammo stays diegetic on the weapon. |
| Loadout primary, sidearm, blade (round 8); then provisional primary, secondary, tactical (9:58 PM) | Four slots: primary, sidearm, blade, tactical (10:00 PM). |
| v0.1.0 controls: CTRL slide, F grapple, Q reload, V speed | Round 17: C slide or crouch, hold Shift sprint, Q gadget, G grenade, T inspect, Tab tablet. Reload and grapple keys follow the current input map. |
| Story: light lore through signage only (round 1); story year 2084 placeholder | A full live service story is wanted but still open (section 11); draft year 2087. |
| Discord or Steam login for the leaderboard later | Steam login only (round 7). Callsign for the demo. |
| 240+ fps lock target at 1440p or 4K ultra, then uncapped (round 20) | 240 fps target on the 5080 (round 6, Competitive preset at 1440p) plus a 60 to 120 fps Max Quality 4K preset; 90 fps on low at minimum spec. |
| Claude Code may go over the plan | Claude Code stays inside the plan, no overage. |
| Release every version, then milestones only | One v0.2.0-preview release a week with Windows and Mac zips until v0.2.0 (round 9, Dec 14 2026); keep the last 3 dev builds. |
| Rooftop Yard as the first PvP map | Map 01 is the Barracks and Assembly wing, Rooftop Yard is map 02 (round 8, Dec 14 2026). |
| The live arcade hub (jump pads, updraft fans, crumble platforms, boost rings, data shards) | The concept hub rooms: hangar, lounge, armory, briefing room, range (round 8). |
| v0.2.0 tagged when the tablet works end to end | Tablet plus nanobot live assembly plus gunsmith all working end to end (round 8). |
| Nanobot wireframe fill | Grey nanite particle swarm that converges and hardens (round 9). |
| Lighter player budgets (soldier 8k to 20k, arms plus carbine 20k) | 4K budgets: soldier 30k to 40k, arms plus weapon 60k (round 8). |
| Story open, draft only | Canon since Dec 14 2026 12:30 AM, plus the 10:21 AM story answers. |
| Light, readable wear | Medium battle-worn (round 9). |
| Online leaderboard and ghosts in v0.2.0 | Mock only until Steam login (round 10). |
| Sketchfab GLBs with CC BY credits (weekend list) | Third-party assets are CC0 only (round 10). |
