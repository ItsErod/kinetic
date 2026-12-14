# Duet deferred wiring checklist

Edits that Duet's jobs need in files owned by other branches. Duet does not make them (one owner per file, see
docs/kb/questions/20261213-2324-duet-rerouted-shared-files.md and its answer). Claude Code, as integrator, applies
them on godot-claude in one review pass. Until then the new parts stay dormant or run beside the old ones.

Each row: the file, the exact change, the job that needs it, and how to check it.

## Boot and flow

1. **scripts/main.gd** (c53, c54, c56). In `_ready`, after `InputSetup.ensure()`, add:
   ```gdscript
   const GameFlow = preload("res://scripts/flow/game_flow.gd")
   if not GameFlow.should_skip_menu():
       var flow: Node = GameFlow.new()
       add_child(flow)
       flow.call("boot", false)
       return
   ```
   before the PARTS loop. With `--hub`, a headless display or KINETIC_SKIP_MENU set, main.gd keeps building the
   parts itself. Check: the EXE opens in the ready room; Play reaches the hub; `--tablet-tour` prints TABLET TOUR OK;
   the smoke test (headless) still boots straight to the hub.

## In game tablet

2. **scripts/ui/wrist_tablet.gd** (c55). Replace the whole file with one line:
   `extends "res://scripts/tablet/tablet_ingame.gd"`. Its existing PARTS entry then runs the new tablet, and only one
   node answers Tab. Check: Tab in the hub raises the holo tablet with the MAP, OBJECTIVES, SCOREBOARD, LOADOUT,
   SETTINGS, MESSAGES, LOGS and MENU tabs; Tab, Esc or gamepad B lowers it; the tree never pauses.
3. **scripts/player/player.gd** (c55). Multiply the move speed by
   `preload("res://scripts/tablet/tablet_ingame.gd").move_scale(get_tree())` (0.5 while the tablet is up). Mouse look
   already stops because the cursor is visible while the tablet is up. Check: walking speed halves with the tablet up,
   sprint, slide and wall run still work.
4. **scripts/weapons/gun.gd** (c55). At the top of the fire and aim checks:
   `if preload("res://scripts/tablet/tablet_ingame.gd").fire_blocked(get_tree()): return`. Check: clicking on the
   tablet never fires.
5. **scripts/input_setup.gd** (c55). Remove `_key("psx_toggle", KEY_F7)` (the PSX look is gone). tablet_prev (Q, LB)
   and tablet_next (E, RB) and gamepad Y and Back on "tablet" are added at run time by tablet_ui.gd; move them here if
   you prefer one place. Check: F7 does nothing; Q and E switch tablet tabs.
6. **scripts/player/player.gd** (c56). Esc in game opens the tablet main menu with `{"in_match": true}` instead of
   freeing the mouse: call `raise()` on the group "tablet_ingame" node, then `ui.open_menu()` on it. Never pause the
   tree. Check: Esc in the hub shows RESUME and LEAVE MATCH; LEAVE MATCH returns to the ready room.
7. **scripts/ui/tablet_pages.gd** (c56). Retire it: delete the file if nothing references it, else leave it unused.

## Settings

8. **scripts/tablet/page_settings.gd** (godot-mac, c56). Add a row `{"name": "HUD (Colours and frame)", "action":
   "settings_hud"}` if missing, and after each change call `settings_store.apply_key(get_tree(), key, value)`
   (res://scripts/tablet/settings_store.gd). Check: changing the HUD colour on the tablet recolours the visor HUD at once.
9. **scripts/player/player.gd** (s00_M5102). Read the stored settings when the player spawns (the boot apply runs
   before the player exists): camera fov from `settings_store.get_value("fov")`, mouse sensitivity times
   `get_tree().root.get_meta("mouse_sens_mult", 1.0)`, and invert Y from the root meta `invert_y`. Check: a saved fov
   of 105 shows on spawn; sensitivity and invert Y from the CONTROLS page take effect at once.

## HUD

10. **scripts/ui/hud.gd** (c57). The visor HUD (scripts/ui/visor_hud.gd) now draws the speed, compass, health and
    shield. Remove those parts from hud.gd (keep the crosshair, hit markers and anything the visor does not draw).
    Check: no doubled speed or health readouts in the hub.

## Bots and soldiers

11. **Bot spawner** (whoever owns range_bot.gd or the TDM spawner) (D32, D34). On spawn: `register(soldier)` on the
    group "anim_lod" node and `spawn_in(soldier)` on the group "body_assembly" node; on despawn `unregister(soldier)`.
    Check: test_anim_lod stats in a ten bot match stay under the 1.5 ms budget; bots build in out of light at respawn.

## Visual parts (c94 and c97, declined by Duet)

12. **scripts/main.gd PARTS** (c97). The visual parts live on godot-mac (ambient_dust, facility_stencils,
    floor_markings, hazard_stripes, lens_fx, light_shafts, panel_light, puddle_decals, team_trim) and godot-m5
    (ao_blob_decals, area_lights, camera_look, decal_grime, reflection_rig, volumetric_fog_zones, plus the material
    helpers). Add a PARTS line only for the ones that are Node parts, after their branches merge. Order from the c94
    brief: visual/world_look.gd (already), visual/area_lights.gd, visual/reflection_rig.gd, visual/decal_grime.gd,
    visual/floor_markings.gd, visual/puddle_decals.gd, visual/ao_blob_decals.gd, visual/ambient_dust.gd,
    visual/volumetric_fog_zones.gd, hub/hub_columns.gd, hub/hub_catwalks.gd, hub/hub_pipes_trays.gd,
    hub/hub_doorways.gd, hub/hub_cover_props.gd, visual/hazard_stripes.gd, visual/facility_stencils.gd,
    visual/lens_fx.gd, visual/light_shafts.gd. Check the p95 frame time after each batch (16.7 ms or less).
    visual/quality_presets.gd (c98) is already in Duet's PARTS.
13. **Hub files** (c97): MaterialLib materials on range targets (white and orange rings on dark), ammo pickups, the
    hub_dressing.gd props, the elevator and the sliding door; visual/team_trim.gd on spawn pads and zone edges.
    Check: probe screenshots of the range show readable targets; no flat grey surface over 2 square metres.
14. **scripts/hub/hub_builder.gd** (c93). Once visual/material_lib.gd exists: `_box()` takes a `kind: String` and
    uses MaterialLib with world triplanar UVs at 1 per 2 m; floor concrete_floor (drop the roughness 0.12 metallic 0.4
    mirror floor), perimeter concrete_wall, wallrun walls metal_painted light grey, ramp rubber, neon strips
    emissive_red or emissive_blue with a matching low light. Keep every collision shape and group name. Check: smoke
    test passes; probe hub shots show textured concrete and metal and no mirror floor.
