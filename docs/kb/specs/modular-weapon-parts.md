# Modular weapon parts (attachments)

Owner: KINETIC Art. Status: input views ready, Hunyuan jobs NOT submitted yet (queued after the current helmet, technician and couch batch). Written Dec 14, 2026, about 4:45 PM ET.

Decision (Ethan, Dec 14 2026, 4:06 PM ET, via the lead): modular gun parts made with Hunyuan3D for the carbine, sidearm and SMG we already have, 2 options per slot: optic, barrel and muzzle, stock, magazine, grip and underbarrel, handguard and rail. Slots that don't fit the sidearm are skipped. Each part snaps to named sockets on its base gun and carries a small stat tradeoff; art leaves a stats placeholder per part and the code side fills it. Team-neutral, grounded near-future military, no third-party art.

Related: hunyuan-asset-manifest.md (every published part gets a row, source=hunyuan, licence credit wording, never used for training), hunyuan3d-local-server.md, the nanobot assembly shader brief (parts assemble layer by layer).

## Frame (parts.json schema 1)
- Units cm. Y along the barrel (muzzle +), Z up with the bore axis at Z 0, X across (right +).
- Origin on the bore axis at the receiver centre of each base gun.
- Every socket faces +Y (forward) with +Z up. A part's local frame is the gun frame translated so the socket is at 0: the part's attach point is at its own origin.
- Part glbs export in the engine convention used by the weapons (metres, +Y up, muzzle toward -Z), with an empty named attach at the origin.

## Sockets, measured from the real base models
Measured with trimesh on Dec 14, 2026: every socket point is within 0.1 cm of the base surface on the carbine and pistol, and within 0.5 cm on the SMG (its optic sits in a rail slot and the mag point is inside the open magwell). sock_grip is reserved.

### Carbine
Base: in-game code-built mesh, godot/scripts/game/weapon_models.gd _build_carbine (godot-port 91060780); no carbine glb exists yet. Reconstructed and measured with trimesh: /workspace/gun-parts/base/carbine_code_ref.glb.
Origin: bore axis (barrel centre y 0.052) at the upper receiver centre (z -0.06). To engine: godot weapon space (m, barrel -Z, up +Y): x = X/100, y = Z/100 + 0.052, z = -Y/100 - 0.06.

| socket | pos X, Y, Z (cm) | Godot pos (m) | insertion / up axis | clearance X | clearance Y | clearance Z | replaces or hides | sits on | notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sock_optic | 0, 0, 4.35 | 0, 0.0955, -0.06 | 0, 0, 1 | -2.6..2.6 | -11.5..11.5 | 4.35..12 | holo sight (base 'optic', Y -3.5..3.5, Z 4.1..9.85) | upper receiver | Picatinny slot top. Clamp jaws may wrap the rail sides down to Z 3.0 within |X| <= 1.6. Optic must stay on the upper rail (Y -12..12) so handguard swaps never cut it. |
| sock_rail_handguard | 0, 12, 0 | 0, 0.052, -0.18 | 0, 0, 1 | -2.8..2.8 | 12..42.5 | -3.2..4.35 | handguard (Y 12..42), the top rail section Y 12..40 (split the base rail at Y 12), status strip stays on the upper | upper receiver front face | Length fixed at 30.0 cm so the front face lands at Y 42.0 (sock_muzzle). Bore hole at least 2.2 cm. Top rail top at Z 4.35 like the base. Each handguard carries its own sock_underbarrel empty. |
| sock_muzzle | 0, 42, 0 | 0, 0.052, -0.48 | 0, 0, 1 | -2..2 | 42..62 | -2..2 | exposed barrel (Y 42..54) and slotted flash hider (Y 53..57.5) | handguard front face (on the bore) | Barrel-and-muzzle parts include the exposed barrel. OD at most 4.0. Part carries a muzzle_tip empty that becomes the Muzzle marker (base Muzzle at Y 57.5). |
| sock_stock | 0, -12, -0.2 | 0, 0.05, 0.06 | 0, 0, 1 | -2.6..2.6 | -38..-12 | -10.5..3.5 | buffer tube (Y -30..-13), stock body (Y -33..-18) and butt pad (Y -35..-33) | lower receiver rear face, on the buffer tube axis (Z -0.2) | Stock parts include their own buffer tube or receiver block from Y -12. Keep clear of the charging handle: nothing above Z 1.6 between Y -14 and -12. |
| sock_mag | 0, 1.9, -10.75 | 0, -0.0555, -0.079 | 0, 0, 1 | -1.6..1.6 | -3..12 | -33..-5.25 | magazine (base 'mag') | magwell mouth (lower face of the magwell) | Attach point is the centre of the mag body in the magwell mouth plane. The top 5.5 cm (Z -10.75..-5.25) sits inside the well: footprint Y -1.4..5.2, width at most 2.6 there. STANAG only, curved forward. |
| sock_underbarrel | 0, 27, -2.6 | 0, 0.026, -0.33 | 0, 0, 1 | -2.6..2.6 | 17..37 | -13..-2.6 | nothing (bottom M-LOK face) | handguard bottom (GripLeft marker area, Y 27) | Part attach point is the top centre of its mount base; it hangs in -Z. When a handguard part is fitted, use that part's sock_underbarrel empty. |
| sock_grip | 0, -8.4, -6.2 | 0, -0.01, 0.024 | 0, 0, 1 | -1.6..1.6 | -14..-4.5 | -17..-6.2 | pistol grip (reserved) | lower receiver underside | Reserved, no parts this round (grip axis raked 18 deg back). |

### Sidearm (pistol)
Skipped slots: stock, handguard and rail, grip (the grip is the frame).

Base: in-game code-built mesh, godot/scripts/game/weapon_models.gd _build_pistol; no pistol glb exists yet. Reconstructed: /workspace/gun-parts/base/pistol_code_ref.glb.
Origin: bore axis (y 0.045) at the slide centre (z -0.06). To engine: godot weapon space: x = X/100, y = Z/100 + 0.045, z = -Y/100 - 0.06.

| socket | pos X, Y, Z (cm) | Godot pos (m) | insertion / up axis | clearance X | clearance Y | clearance Z | replaces or hides | sits on | notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sock_optic | 0, -4.5, 1.1 | 0, 0.056, -0.015 | 0, 0, 1 | -1.45..1.45 | -9..-0.5 | 1.1..4.6 | RMR (base 'optic': plate, hood, lens) | slide top (moves with the slide) | Locked concept: optic at the rear of the slide with a low co-witness front sight. Window centre about Z 2.9 to 3.2 so the front sight top (about Z 1.95) co-witnesses in the lower third. |
| sock_muzzle | 0, 10, 0 | 0, 0.045, -0.16 | 0, 0, 1 | -1.6..1.6 | 10..26 | -1.6..1.6 | nothing (base barrel crown Y 9.5..10 stays) | barrel crown (fixed to the frame, NOT the slide) | OD at most 3.2 so it stays under the sight line. Part carries muzzle_tip (base Muzzle at Y 10.0). |
| sock_mag | 0, -8.72, -14.29 | 0, -0.0979, 0.0272 | 0, 0.276, 0.961 | -1.6..1.6 | -11.5..-5.5 | -30..-14.29 | magazine base plate (base 'mag') | grip bottom face (mag well mouth) | Insertion axis raked 16 deg (up = 0, 0.276, 0.961). Attach point is where the base plate meets the grip; up to 9 cm of mag body above it is hidden inside the grip. Clearance below the grip measured along -up, up to 15 cm. |
| sock_underbarrel | 0, 4.5, -4.3 | 0, 0.002, -0.105 | 0, 0, 1 | -1.8..1.8 | 1..12 | -8.5..-4.3 | nothing (dust cover rail) | frame dust cover, under the slide | Clamp from Y 1.0 forward (trigger guard front at Y 0.3). |

### SMG (v2, slim MPX class)
Base: SMG v2 Blender build, C:\Users\ethan\kinetic-refs\assets\models\weapons\smg_ref\v2\stage\model.glb (from build_smg_v2.py, parts.json v2); measured per node with trimesh.
Origin: bore axis at the receiver centre (parts.json v2 origin). To engine: glTF / Godot (m, -Z forward, +Y up): x = X/100, y = Z/100, z = -Y/100 (same origin).

| socket | pos X, Y, Z (cm) | Godot pos (m) | insertion / up axis | clearance X | clearance Y | clearance Z | replaces or hides | sits on | notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sock_optic | 0, 1, 4.25 | 0, 0.0425, -0.01 | 0, 0, 1 | -2.6..2.6 | -9..9 | 4.25..11.5 | Aimpoint Micro style sight (smg_sight_1..3) | top rail over the upper | Clamp zone Z 2.6..4.25 within |X| <= 1.6. Stay off the folded flip-up irons near the rail ends. |
| sock_rail_handguard | 0, 9, 0 | 0, 0, -0.09 | 0, 0, 1 | -1.8..1.8 | 8.4..23.2 | -3..4.25 | smg_handguard_1, smg_handguard_2, smg_qd_f and the rail section Y 9..23 (split the base rail at Y 9) | upper front face | Length fixed at 14.0 cm, front face at Y 23.0. May sleeve back to Y 8.4 over the upper nose like the base. Carries its own sock_underbarrel empty. |
| sock_muzzle | 0, 23, 0 | 0, 0, -0.23 | 0, 0, 1 | -1.8..1.8 | 23..43 | -1.8..1.8 | long suppressor (smg_muzzle, Y 23..34.2) | handguard front face (on the bore) | Base has no exposed barrel, so parts include a barrel stub. OD at most 3.6. Carries muzzle_tip. |
| sock_stock | 0, -14.9, 0 | 0, 0, 0.149 | 0, 0, 1 | -2.6..2.6 | -36..-14.9 | -9..3 | skeleton folding stock (smg_stock_1, smg_stock_2) | hinge block rear face (hinge stays) | Stock knuckle meets the hinge at Y -14.9 (base stock tube enters to Y -13.5). Folds to the left (-X) later, keep the left face flat-ish. |
| sock_mag | 0, 3.85, -8.3 | 0, -0.083, -0.0385 | 0, 0, 1 | -1.5..1.5 | 0..14 | -32..-3.2 | 25 round smoked mag (smg_mag_1..4) | magwell mouth (lower face of smg_lower) | Top 5.1 cm (Z -8.3..-3.2) is inside the well: footprint Y 2.15..5.55, width at most 2.2 there. |
| sock_underbarrel | 0, 15, -2.6 | 0, -0.026, -0.15 | 0, 0, 1 | -2..2 | 10..20 | -12..-2.6 | nothing | handguard bottom | QD tab at Y 20.4..21.6 stays clear. Use the fitted handguard's sock_underbarrel empty. |
| sock_grip | 0, -6.8, -8.3 | 0, -0.083, 0.068 | 0, 0, 1 | -1.6..1.6 | -12.5..-1.5 | -15..-8.3 | angled grip (reserved) | lower underside | Reserved, no parts this round. |

## Base gun prerequisites (code side)
- Socket nodes: add a Marker3D per socket under the weapon root, named exactly as above (sock_optic, sock_muzzle, sock_stock, sock_mag, sock_underbarrel, sock_rail_handguard, sock_grip), at the Godot positions in the tables, no rotation.
- Split the base mesh into named pieces so a fitted part can hide what it replaces: optic, rail_rear and rail_front (carbine split at Y 12, SMG at Y 9), handguard, barrel, muzzle, buffer_tube, stock, mag (pistol: mag_base). The current code-built carbine and pistol are one MeshInstance3D per weapon, so this is needed before parts can swap.
- A fitted handguard part brings its own sock_underbarrel empty; a fitted muzzle part brings a muzzle_tip empty that replaces the Muzzle marker.
- Pistol sock_optic is a child of the slide (moves with it); pistol sock_muzzle is fixed to the barrel and frame.

## Part list (32 parts: carbine 12, SMG 12, pistol 8)
| # | job id | gun | slot | option | part | L x W x H cm (Y x X x Z) | tri budget | socket | tradeoff hint (code side decides) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | wpart_carbine_optic_a | carbine | optic | A | Compact 1-4x LPVO on cantilever mount | 22 x 4.6 x 7.5 | 3000 | sock_optic | more zoom, slower ADS |
| 2 | wpart_carbine_optic_b | carbine | optic | B | Fixed 2.5x prism sight | 11 x 5 x 6.5 | 3000 | sock_optic | medium zoom, slight ADS cost |
| 3 | wpart_carbine_mag_a | carbine | mag | A | 40-round curved STANAG magazine | 7 x 2.6 x 25 | 2000 | sock_mag | 40 rounds, slower reload and ADS |
| 4 | wpart_carbine_mag_b | carbine | mag | B | 30-round windowed polymer STANAG | 6.6 x 2.6 x 21 | 2000 | sock_mag | faster reload, ammo window |
| 5 | wpart_carbine_muzzle_a | carbine | muzzle | A | Exposed barrel with 3-prong flash hider | 17 x 2.4 x 2.4 | 2000 | sock_muzzle | less flash, small recoil gain |
| 6 | wpart_carbine_muzzle_b | carbine | muzzle | B | Barrel with quick-detach suppressor | 18 x 3.6 x 3.6 | 2000 | sock_muzzle | quieter, longer, slower ADS |
| 7 | wpart_carbine_stock_a | carbine | stock | A | Fixed polymer stock with cheek riser | 24 x 4.4 x 13 | 4000 | sock_stock | less recoil, slower ADS and sprint to fire |
| 8 | wpart_carbine_stock_b | carbine | stock | B | Collapsible twin-rod PDW stock | 17 x 4.2 x 11 | 4000 | sock_stock | faster ADS, more recoil |
| 9 | wpart_carbine_underbarrel_a | carbine | underbarrel | A | Angled foregrip | 10 x 3 x 4 | 3000 | sock_underbarrel | less horizontal recoil |
| 10 | wpart_carbine_underbarrel_b | carbine | underbarrel | B | Short vertical grip with weapon light | 8 x 3.6 x 9 | 3000 | sock_underbarrel | less vertical recoil, light, slower ADS |
| 11 | wpart_carbine_handguard_a | carbine | handguard | A | Slim round free-float handguard | 30 x 4.4 x 7 | 6000 | sock_rail_handguard | lighter, faster ADS |
| 12 | wpart_carbine_handguard_b | carbine | handguard | B | Quad Picatinny rail with covers | 30 x 5.2 x 7.4 | 6000 | sock_rail_handguard | heavier, steadier aim |
| 13 | wpart_smg_optic_a | smg | optic | A | Compact holographic sight | 9.5 x 4.5 x 6.5 | 3000 | sock_optic | bigger window, slight ADS cost |
| 14 | wpart_smg_optic_b | smg | optic | B | Open-plate reflex sight on low mount | 5 x 3 x 4.2 | 3000 | sock_optic | fastest ADS |
| 15 | wpart_smg_mag_a | smg | mag | A | 40-round smoked curved magazine | 6.4 x 2.2 x 28 | 2000 | sock_mag | 40 rounds, slower reload and ADS |
| 16 | wpart_smg_mag_b | smg | mag | B | 20-round short magazine | 6 x 2.2 x 14 | 2000 | sock_mag | 20 rounds, fastest reload and ADS |
| 17 | wpart_smg_muzzle_a | smg | muzzle | A | Barrel stub with 3-lug flash hider | 6 x 2.2 x 2.2 | 2000 | sock_muzzle | louder, faster handling |
| 18 | wpart_smg_muzzle_b | smg | muzzle | B | K-length suppressor | 12 x 3.4 x 3.4 | 2000 | sock_muzzle | quieter, shorter than the base can |
| 19 | wpart_smg_stock_a | smg | stock | A | Telescoping twin-rod stock | 18 x 3.6 x 10 | 4000 | sock_stock | balanced, adjustable look |
| 20 | wpart_smg_stock_b | smg | stock | B | Solid folding polymer stock | 20 x 3.4 x 11 | 4000 | sock_stock | least recoil, slowest ADS |
| 21 | wpart_smg_underbarrel_a | smg | underbarrel | A | Hand stop | 6 x 2.6 x 2.6 | 3000 | sock_underbarrel | faster ADS, small recoil help |
| 22 | wpart_smg_underbarrel_b | smg | underbarrel | B | Compact vertical grip with light | 7.5 x 3 x 8.5 | 3000 | sock_underbarrel | less recoil, light, slower ADS |
| 23 | wpart_smg_handguard_a | smg | handguard | A | Slim round lightening-slot handguard | 14 x 3 x 6.9 | 6000 | sock_rail_handguard | lighter, faster ADS |
| 24 | wpart_smg_handguard_b | smg | handguard | B | Mini quad Picatinny handguard | 14 x 3.6 x 7.3 | 6000 | sock_rail_handguard | heavier, steadier aim |
| 25 | wpart_pistol_optic_a | pistol | optic | A | Enclosed-emitter mini red dot | 4.6 x 2.6 x 2.6 | 3000 | sock_optic | clearer dot, slight ADS cost |
| 26 | wpart_pistol_optic_b | pistol | optic | B | Low-profile open micro dot | 4.2 x 2.4 x 1.8 | 3000 | sock_optic | fastest ADS, small window |
| 27 | wpart_pistol_mag_a | pistol | mag | A | +5 extended baseplate magazine | 5.2 x 3.2 x 5 | 2000 | sock_mag | +5 rounds |
| 28 | wpart_pistol_mag_b | pistol | mag | B | 31-round extended stick magazine | 3.6 x 2.6 x 24 | 2000 | sock_mag | 31 rounds, slow reload, slower ADS |
| 29 | wpart_pistol_muzzle_a | pistol | muzzle | A | Compact two-port compensator | 3.5 x 2.6 x 2.6 | 2000 | sock_muzzle | less muzzle rise |
| 30 | wpart_pistol_muzzle_b | pistol | muzzle | B | Compact pistol suppressor | 15 x 3 x 3 | 2000 | sock_muzzle | quieter, slower draw and ADS |
| 31 | wpart_pistol_underbarrel_a | pistol | underbarrel | A | Compact weapon light | 6.5 x 2.6 x 3 | 3000 | sock_underbarrel | light, tiny ADS cost |
| 32 | wpart_pistol_underbarrel_b | pistol | underbarrel | B | Weapon light with laser module | 7.5 x 3 x 3.6 | 3000 | sock_underbarrel | better hipfire, slower ADS |

Grip and underbarrel is one slot: both options mount on sock_underbarrel (foregrips, hand stops, lights). Pistol grip swaps are not in this round.

## Part metadata (models-review meta.json, written last)
```json
{
 "id": "wpart_carbine_optic_a", "name": "Compact 1-4x LPVO on cantilever mount", "category": "weapon_part",
 "gun": "carbine", "slot": "optic", "option": "a", "socket": "sock_optic",
 "replaces": ["optic"], "dims_cm": [22, 4.6, 7.5], "budget": 3000, "tris": 0, "lods": [1.0, 0.5, 0.25],
 "source": "hunyuan", "stats": {"ads_time": null, "recoil": null, "mobility": null, "notes": "placeholder, code side fills"},
 "tradeoff_hint": "more zoom, slower ADS", "version": 1, "status": "pending", "created": "", "notes": ""
}
```
Slot specific stats (capacity for mags, zoom for optics) can be added by the code side under stats; art does not set numbers.

## Production and acceptance (full brief: kinetic-refs\pipeline\briefs\hunyuan_gun_parts.md)
- Hunyuan single-image jobs, octree 380, steps 50, Paint on when VRAM allows, seed 1234. GPU work yields to builds and tests (gpu-busy.flag, pipeline\gpu-lock.ps1).
- Cleanup on local workers: scale to the cm spec, align the attach point to 0, smoothing, LOD0/1/2 at 100/50/25 percent of budget, one simple collision shape, wpart_<id>.glb plus _lod1 and _lod2.
- Accept only when the part snaps to its socket with no gap over 2 mm and no clipping through the base (outside the listed insert zones), and a render shows both options swapped on the base.
- Input views: models-review\wpart_<gun>_<slot>_<option>\input\views\front.png and front_rgba.png (1024 px, about 86 percent fill), made by KINETIC Art with our own image generator from text specs. No web images, no SM-237 or DissonantVoid assets anywhere near this.
- Nothing from this goes in the repo until Ethan approves; no images in docs.

## Open questions
1. The carbine and pistol in game are code-built (weapon_models.gd); no base glb exists. Sockets are measured on those shapes. The Hunyuan carbine base spec (parts.json, 80.3 cm) is shorter than the code-built carbine (92.5 cm with stock), so whichever base wins, re-measure and keep the sockets in the base glb as empties.
2. The code-built pistol has no front sight; the locked concept needs a low co-witness post (about Z 1.95 top, near Y 7.5).
3. The SMG sockets are on the v2 Blender reference, which is not in game yet (the game SMG is still the old code shape).
