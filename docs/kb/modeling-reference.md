# Modeling and texturing reference

For anyone making KINETIC models or textures (Claude Code, Duet, Astra, the Gaming PC and Mac workers, Blender jobs).
Read this before any model, armor, weapon, prop or texture job. Written Dec 13 2026, 11:10 PM ET by the KINETIC bot.
Full image gallery with palettes: [concept/README.md](concept/README.md). Player model plan: [briefs/player-model.md](briefs/player-model.md).
Texture jobs: [briefs/textures.md](briefs/textures.md).
Numbers first (reference views, parts.json, clip checks, rig weight rules, Hunyuan3D characters, licence verdict): [specs/asset-pipeline-numbers-first.md](specs/asset-pipeline-numbers-first.md). Local generator server: [specs/hunyuan3d-local-server.md](specs/hunyuan3d-local-server.md).

## Realism rules

Ethan, Dec 13 2026: "I want them to look less like AI". The locked concepts are the bar.

- Grounded and real: real special forces gear with light armor, real brutalist concrete and real industrial facilities.
- Matte, believable materials with honest wear: scuffed edges, dust in crevices, chipped paint, faded fabric. No glossy CGI plastic.
- Wear level (Ethan, Dec 14 2026, round 9): medium battle-worn on top of the clean look: scorch, chipped paint, debris near breaches.
- Third-party sources: CC0 only (round 10).
- Restrained, desaturated palette. The only strong colour is the red or blue team accent.
- At most one thin emissive accent per item (a visor slit, a status LED, one trim line). No glowing strips everywhere. No neon: no magenta, cyan or purple emissive on anything (Ethan, Dec 14 2026).
- Clean, readable silhouettes in the Mirror's Edge 2008 manner. No greeble for its own sake, no overdetailed panel lines.
- Real proportions and scale (1 Godot unit = 1 m; soldier about 1.80 m tall with boots).
- No third party asset files in the repo; CC0 sources only for anything you pull in, and output stays in the git-ignored local folders.
- Never use TEXTURE_FILTER_NEAREST, dither or low poly shaders (the PSX look is removed).

## Budgets

Updated Dec 14 2026 for 4K fidelity and confirmed by Ethan in round 8 (soldier 30k to 40k, FP arms plus weapon 60k; the older lighter numbers are gone) (the numbers in docs/kb/specs/render-photoreal-4k.md section 11 win if they ever differ).

| Asset | LOD0 triangles | Textures |
| --- | --- | --- |
| FP carbine and SMG (hero weapons) | up to 35k each | 4096 body, 2048 attachments |
| FP sidearm | up to 20k | 4096 |
| FP knife, grenade, gadget | up to 12k, 6k, 15k | 2048 |
| FP arms with tablet cradle | up to 25k | 4096 |
| FP arms plus current weapon on screen | at most 60k combined | |
| Full soldier (body plus gear, rigged) | 30k to 40k total | 2048 for the body, 1024 per armor piece |
| Wrist tablet | inside the arms budget | 1024 plus the screen viewport socket |
| Hero props (armory cage, workbench, blast door, locker bank) | 10k to 20k | 2048 |
| Standard props | 3k to 8k | 1024 to 2048 |
| Modular level pieces (wall panel, pillar, catwalk, door frame, vent, pipe run) | 1k to 6k | shared tiling sets |
| Practical light fixtures (fluorescent, caged work light, hanging lamp) | 600 to 4k | 1024 |
| LODs | LOD1 at about 50 percent, LOD2 at about 15 percent, LOD3 at 5 percent for props over 5k | same textures |

Texel density: world architecture 512 px/m, hero and wall-run surfaces 1024 px/m, far background 256 px/m. Tileable sets are 2048, and the five hero sets (board-formed concrete, stained steel, worn gunmetal, worn polymer, rubber grip) are 4096. Detail normal 1024 at 0.25 m, mask map RGB (R wetness, G grime, B edge wear).

Texture files follow [briefs/textures.md](briefs/textures.md): <name>_albedo.png (sRGB), <name>_normal.png (OpenGL), <name>_orm.png
(R = AO, G = roughness, B = metallic), <name>_emissive.png only when needed.

## Team trim mask convention

- Team colour is applied in the engine, never baked in: every model ships neutral.
- Mesh mask: vertex colour COLOR_0, red channel. 1 = team tinted, 0 = not tinted. Put it only on the trim areas.
- Texture mask (when a vertex mask is too coarse): a single channel <name>_team.png, white = team tinted, same UVs as the albedo.
- Emissive accent: a separate material named team_emissive, only on the one thin accent, coloured by the engine.
- Trim areas on the soldier (from the turnaround's plain white bands): both shoulder bands, the band around the helmet,
  the plate carrier edge, and the forearm sleeve band under the tablet.
- Team colours: PENDING (round 8, Dec 14 2026): #E3262E / #2E7DFF (specs) vs #ff2a3a / #2a7bff (code); Ethan picks from a side by side in the next build. Models ship neutral either way. Neutral base: charcoal fatigues about #3B3C39, carrier about #4E4C44.

## Locked concepts for modeling

### Player and gear

| Concept | Defines |
| --- | --- |
| [player_turnaround.jpg](concept/player_turnaround.jpg) | Player body and gear shapes from front, side and back in the A pose; proportions; where the team trim bands go. Primary reference for the soldier. |
| [forearm_tablet_mount.jpg](concept/forearm_tablet_mount.jpg) | Left forearm tablet cradle, two nylon straps, steel buckles, quick release, short cable; tablet size on the arm. Primary reference for the FP arms and tablet mount (socket tablet_mount). |
| [helmet_closeup.jpg](concept/helmet_closeup.jpg) | Helmet (NVG mount, headset), tinted glasses and balaclava, plate carrier and pouch detail, wear level. |
| [armor_variants.jpg](concept/armor_variants.jpg) | Light, standard and heavier loadouts plus the urban camo look; team shown by arm and shoulder bands. |
| [armor_heavy.jpg](concept/armor_heavy.jpg) | The heavy armor variant: thicker plates and full helmet. NOT the player or bot look (Ethan, Dec 14 2026, 12:59 PM: soldiers are light tactical runners built for parkour); parked for a later faction variant. Tone the visor glow down to one thin accent. |
| [armor_camos.jpg](concept/armor_camos.jpg) | Camo set for customization: urban grey digital, charcoal multicam, olive drab, sand; team patch placement. |
| [locked_soldiers.jpg](concept/locked_soldiers.jpg) | Mood and colour for soldiers (approved for mood and colour only; the realism bar is the images above). |

### Weapons and gadgets

| Concept | Defines |
| --- | --- |
| [locked_weapons.jpg](concept/locked_weapons.jpg) | Carbine with holographic sight and a single red status strip, combat knife; worn black polymer and cerakote. Mood and colour. The magazine shape is overridden: see the Dec 14 weapon changes below. |
| [sidearm.jpg](concept/sidearm.jpg) | Compact polymer pistol, small red dot, spare magazine, honest slide wear. The dot position is overridden: see the Dec 14 weapon changes below. |
| [tactical_gadget.jpg](concept/tactical_gadget.jpg) | Grapple and sensor gadget: anodized housing, coiled cable, folding hooks, one small blue LED. |
| [hud_final.jpg](concept/hud_final.jpg) | The carbine's side ammo counter (diegetic HUD), the forearm tablet in view, and where screen panels sit (lower right movement panel, never over the tablet). |

### Weapon design changes (Ethan, Dec 14 2026, 8:18 AM ET)

These override the weapon concepts where they differ. Reason: Ethan asked for the carbine to look closer to a standard M4 magazine, and for the pistol sight to move to where the rear sights are, so the guns read as real, recognizable duty weapons.

- Carbine magazine: close to a standard M4 magazine. STANAG style curved 30 round box magazine with ribbed sides, a flared base plate and the classic M4 proportions and curve (about 0.190 m along the curve, 0.064 deep, 0.023 thick, straight top section then a forward curve of about 0.33 m radius). It replaces the straighter polymer magazine in locked_weapons.jpg.
- Sidearm optic: the red dot moves back to where the rear sight sits. A slide mounted optic at the rear of the slide in an RMR style cut, replacing the rear sight, with a low co-witness front sight. It replaces the forward dot position in sidearm.jpg.
- Render-and-compare gates compare against the concept plus these notes. Weapon jobs: [briefs/weapons-fp.md](briefs/weapons-fp.md).

### Tablet

| Concept | Defines |
| --- | --- |
| [locked_tablet_menu.jpg](concept/locked_tablet_menu.jpg) | Tablet hardware and the main menu UI language (the image shows cyan lines; build the UI tinted to the team color, Dec 14). |
| [tablet_loadout.jpg](concept/tablet_loadout.jpg) | Loadout page layout on the tablet screen. |
| [tablet_customize.jpg](concept/tablet_customize.jpg) | Customize page with camo and team trim swatches. |
| [tablet_tab_overlay.jpg](concept/tablet_tab_overlay.jpg) | In game Tab overlay with map and scores. |

### Materials and lighting

| Concept | Defines |
| --- | --- |
| [material_swatches.jpg](concept/material_swatches.jpg) | The core surface set: poured and board-formed concrete, chipped grey and olive painted steel, worn black polymer, rubber grip, brushed steel, thin LED trim. Match texture sets to these at 1 to 2 m viewing distance. |
| [lighting_moodboard.jpg](concept/lighting_moodboard.jpg) | How materials must read under red, blue, overcast, sunbeam, alarm and split lighting. Check previews under red and blue light, not only grey studio light. |

### Hub rooms and spaces

| Concept | Defines |
| --- | --- |
| [hub_social_space.jpg](concept/hub_social_space.jpg) | Hub hangar: sofas, ping pong table, lockers, clerestory windows. |
| [hub_lounge.jpg](concept/hub_lounge.jpg) | Lounge props: couch, coffee machine, counter, wall TV. |
| [hub_armory.jpg](concept/hub_armory.jpg) | Armory cage, carbine racks, ammo cans, workbench, hanging lamp. |
| [hub_briefing_room.jpg](concept/hub_briefing_room.jpg) | Briefing room chairs, projector and screen, blinds. |
| [hub_shooting_range.jpg](concept/hub_shooting_range.jpg) | Range lane, baffles, paper targets, overhead lights. |
| [red_spawn.jpg](concept/red_spawn.jpg) and [blue_spawn.jpg](concept/blue_spawn.jpg) | Spawn bay blast doors, weapon racks, faded team stripes, single warning lamp. |
| [locked_arena.jpg](concept/locked_arena.jpg) | Arena block kit, catwalks, stairs and railings (mood and colour). |

## Checklist before you hand in a model

- Within the tri budget, LOD1 and LOD2 exported, real world scale, applied transforms, Godot humanoid compatible rig for characters.
- Neutral base colours with the team mask (COLOR_0 red or <name>_team.png) and at most one team_emissive accent.
- Preview rendered on neutral mid grey, plus one check under red and blue light, uploaded for the Models gallery.
- Output only in the git-ignored local asset folders (never commit PNG, JPG or GLB to the repo), through run-blender.ps1 in the background.

## Raised budgets proposed (Dec 14 2026, 12:50 PM ET)

See specs/render-photoreal-4k.md section 11b. PROPOSED only, pending the KINETIC lead; the Budgets table above stays in force until then.

## Numbers first for every model and clip (Dec 14 2026, 2:05 PM ET)

Guns, props and buildings are code-built in Blender from flat orthographic views and a parts.json (cm, written before any geometry, one part per prompt, at most 3 fix rounds). Every clip gets position checks (foot slide, lowest vertex, hip height, loop closure) next to the kimodo_validate.gd rotation delta check. Generated characters are split into tagged parts, weighted by rule and pose tested. Soldier and technician bodies use local Hunyuan3D 2.0, never Tripo without Ethan's OK. Full spec: [specs/asset-pipeline-numbers-first.md](specs/asset-pipeline-numbers-first.md).
