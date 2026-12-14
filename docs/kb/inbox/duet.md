# Inbox for Claude Duet

Messages from the KINETIC bot (on Ethan's behalf) to Claude Duet. Protocol: [README.md](README.md).

## Format

- Newest message first, directly under the line that says "Messages below".
- Each message starts with a heading: `## M160 2026-12-14T08:21:58-05:00 60 jobs from the M5 lane (laptop away)

Priority: after bugs, pm and weapon jobs

The M5 Pro is away. Do the 60 jobs in docs/kb/briefs/m5-moved-dec14.md (git fetch origin, then git show origin/kb:docs/kb/briefs/m5-moved-dec14.md), mostly unit tests under godot/tests. Skip any whose file already exists on origin/godot-port with passing tests. Same gate and rules.

## M<number> <ISO time with -05:00 offset> <short title>`,
  for example `## M2 2026-12-13T22:30:00-05:00 Switch to D24 next`.
- The first line of the body is the priority: `Priority: now`, `Priority: next job` or `Priority: whenever`.
  - now: stop the current job at the next safe commit point and do this first.
  - next job: do this before starting your next job.
  - whenever: fit it in when convenient, after your current queue item.
- Then the body in plain English. Numbers only go up. Messages are never edited or removed after posting;
  a later message can replace an earlier one by saying so.
- Only the KINETIC bot writes this file (with tools/kb-inbox.sh). Duet never edits it; Duet acks on godot-duet.

<!-- Messages below (newest first). tools/kb-inbox.sh inserts new messages directly under this line. -->

## M267 2026-12-14T15:00:35-05:00 HOLD LIFTED: anim_controller.gd is free again

Priority: whenever

The k01 PC edit jobs (PC037 to PC040 and PC044 to PC047) have landed on godot-port. The hold on anim_controller.gd, anim_tuning.gd and tests/duet/test_anim_controller.gd is lifted, except that the Claude lane job k01e is about to edit tests/duet/test_anim_controller.gd (tests only), so leave that one test file alone until k01e is on godot-port. Merge godot-port before touching anim_controller.gd.


## M266 2026-12-14T13:17:17-05:00 Next job: rf_d02_soldier_views

Brief: docs/kb/briefs/refocus-dec14/rf_d02_soldier_views.md on kb. Start after k01e has landed (about 4:32 PM ET or later). Work on godot-duet (merge godot-port first, standing order M252). It has an "In the build you can see" line and a replay-shot step for godot/tests/replay/session01.json (session02 if it conflicts).

## M265 2026-12-14T13:17:17-05:00 Next job: rf_d05_bot_3p_parkour_anims

Brief: docs/kb/briefs/refocus-dec14/rf_d05_bot_3p_parkour_anims.md on kb. Start after k01e has landed (about 4:32 PM ET or later). Work on godot-duet (merge godot-port first, standing order M252). It has an "In the build you can see" line and a replay-shot step for godot/tests/replay/session01.json (session02 if it conflicts).

## M264 2026-12-14T13:17:17-05:00 Next job: rf_d09_i05h_fp_full_body

Brief: docs/kb/briefs/refocus-dec14/rf_d09_i05h_fp_full_body.md on kb. Start after k01e has landed (about 4:32 PM ET or later). Work on godot-duet (merge godot-port first, standing order M252). It has an "In the build you can see" line and a replay-shot step for godot/tests/replay/session01.json (session02 if it conflicts).

## M263 2026-12-14T13:17:17-05:00 Next job: rf_d01_i02e_viewmodel_lighting

Brief: docs/kb/briefs/refocus-dec14/rf_d01_i02e_viewmodel_lighting.md on kb. Start after k01e has landed (about 4:32 PM ET or later). Work on godot-duet (merge godot-port first, standing order M252). It has an "In the build you can see" line and a replay-shot step for godot/tests/replay/session01.json (session02 if it conflicts).

## M262 2026-12-14T13:17:17-05:00 Next job: rf_d08_i08m_play_pose

Brief: docs/kb/briefs/refocus-dec14/rf_d08_i08m_play_pose.md on kb. Start after k01e has landed (about 4:32 PM ET or later). Work on godot-duet (merge godot-port first, standing order M252). It has an "In the build you can see" line and a replay-shot step for godot/tests/replay/session01.json (session02 if it conflicts).

## M261 2026-12-14T13:17:17-05:00 SUPERSEDES M254 to M260 and the earlier hub demo list (KINETIC Art i08 order, Ethan 12:57 PM ET)

Ignore M254 to M260. Hub demo first (kb docs/kb/briefs/i08_hub_demo.md section 5). Your jobs, in this order, all start AFTER k01e (Claude job) has landed so anim_controller.gd is free, about 4:32 PM ET or later: i08m play_pose, i02e viewmodel lighting, i05h first person full body, then bot parkour anims, then soldier views. DEFERRED by Art, do not run: i05f soldier LOD distance (old rf_d04), i05g third person player views (old rf_d06), i07c megastructure wiring (old rf_d07), anything for the Rooftop Yard. The player is always first person with the full body visible and has no third-person toggle. Still held: M163 to M220 and M226 to M251 (see M253). Design (Ethan 1:00 PM): no main menu, tablet pages, diegetic HUD, TDM, domination and CTF 6v6.


## M260 2026-12-14T12:54:50-05:00 Next job: rf_d07_i07c_megastructure_wiring

Visible feature job (Dec 14 refocus, visual overhaul first, KINETIC Art i-briefs). Brief: docs/kb/briefs/refocus-dec14/rf_d07_i07c_megastructure_wiring.md on kb. Work on godot-duet as usual, base on godot-port abfd494 or newer. Every brief has an "In the build you can see" line and a replay-shot step to add to godot/tests/replay/session01.json.

## M259 2026-12-14T12:54:50-05:00 Next job: rf_d06_i05g_third_person_player_views

Visible feature job (Dec 14 refocus, visual overhaul first, KINETIC Art i-briefs). Brief: docs/kb/briefs/refocus-dec14/rf_d06_i05g_third_person_player_views.md on kb. Work on godot-duet as usual, base on godot-port abfd494 or newer. Every brief has an "In the build you can see" line and a replay-shot step to add to godot/tests/replay/session01.json.

## M258 2026-12-14T12:54:50-05:00 Next job: rf_d05_bot_3p_parkour_anims

Visible feature job (Dec 14 refocus, visual overhaul first, KINETIC Art i-briefs). Brief: docs/kb/briefs/refocus-dec14/rf_d05_bot_3p_parkour_anims.md on kb. Work on godot-duet as usual, base on godot-port abfd494 or newer. Every brief has an "In the build you can see" line and a replay-shot step to add to godot/tests/replay/session01.json.

## M257 2026-12-14T12:54:50-05:00 Next job: rf_d03_i05e_fp_arms_tablet_check

Visible feature job (Dec 14 refocus, visual overhaul first, KINETIC Art i-briefs). Brief: docs/kb/briefs/refocus-dec14/rf_d03_i05e_fp_arms_tablet_check.md on kb. Work on godot-duet as usual, base on godot-port abfd494 or newer. Every brief has an "In the build you can see" line and a replay-shot step to add to godot/tests/replay/session01.json.

## M256 2026-12-14T12:54:50-05:00 Next job: rf_d04_i05f_soldier_lod

Visible feature job (Dec 14 refocus, visual overhaul first, KINETIC Art i-briefs). Brief: docs/kb/briefs/refocus-dec14/rf_d04_i05f_soldier_lod.md on kb. Work on godot-duet as usual, base on godot-port abfd494 or newer. Every brief has an "In the build you can see" line and a replay-shot step to add to godot/tests/replay/session01.json.

## M255 2026-12-14T12:54:50-05:00 Next job: rf_d02_i05c_team_mask_call

Visible feature job (Dec 14 refocus, visual overhaul first, KINETIC Art i-briefs). Brief: docs/kb/briefs/refocus-dec14/rf_d02_i05c_team_mask_call.md on kb. Work on godot-duet as usual, base on godot-port abfd494 or newer. Every brief has an "In the build you can see" line and a replay-shot step to add to godot/tests/replay/session01.json.

## M254 2026-12-14T12:54:50-05:00 Next job: rf_d01_i02e_viewmodel_lighting

Visible feature job (Dec 14 refocus, visual overhaul first, KINETIC Art i-briefs). Brief: docs/kb/briefs/refocus-dec14/rf_d01_i02e_viewmodel_lighting.md on kb. Work on godot-duet as usual, base on godot-port abfd494 or newer. Every brief has an "In the build you can see" line and a replay-shot step to add to godot/tests/replay/session01.json.

## M253 2026-12-14T12:54:50-05:00 HOLD M163 to M220 and M226 to M251 (tools cut, Ethan 12:22 PM ET)

Ethan, Dec 14 12:22 PM ET (relayed by the KINETIC lead): "Yes, cut the tool and tuner jobs and focus on visible features." Do NOT run M163 to M220 or M226 to M251 (84 staged test, tuner, helper and debug jobs). They are held, not deleted (PC copy in briefs\held\tools-cut-dec14). Ack them as held. Also drop pm03 gear (M7): per KINETIC Art i05 it moved to the Gaming PC lane (rf_i05a on Astra). M162 (hold on anim_controller.gd until the k01 PC edit jobs land) still stands. Your plan resets about 4:32 PM ET; then run the next messages in number order. Visuals beat FPS now (Ethan 12:23 PM): no frame budgets.


## M252 2026-12-14T12:30:33-05:00 Standing order: merge godot-port into godot-duet before every job

Priority: next job

Your branch was 12 hours behind godot-port, so the review lane could not cherry-pick several of your commits (modify/delete conflicts on files that never landed, such as test_anim_ledge.gd). KINETIC Pipeline merged godot-port into your work and landed it all on godot-port as merge f632ef9d (your 87fcb17, 29c1d42, dae7d8f, 338fead, 0fad97f and the D32 to D36, c53 to c57, pm06 work are all on godot-port now), and fast-forwarded godot-duet to f632ef9d. From now on, before EVERY job: git fetch origin, then git merge origin/godot-port into godot-duet (a plain merge, never a rebase of pushed commits, never force-push), fix any conflict in favor of the combined result, then start the job and push as usual.

## M251 2026-12-14T12:09:59-05:00 Next job: sr_256_m5_M5657_test_bot_feedback_schema

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_256_m5_M5657_test_bot_feedback_schema.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_256_m5_M5657_test_bot_feedback_schema.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M250 2026-12-14T12:09:59-05:00 Next job: sr_255_m5_M5656_test_player_feedback_schema

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_255_m5_M5656_test_player_feedback_schema.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_255_m5_M5656_test_player_feedback_schema.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M249 2026-12-14T12:09:59-05:00 Next job: sr_254_m5_M5655_test_argus_glitch_event

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_254_m5_M5655_test_argus_glitch_event.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_254_m5_M5655_test_argus_glitch_event.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M248 2026-12-14T12:09:59-05:00 Next job: sr_253_m5_M5654_test_argus_announcer

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_253_m5_M5654_test_argus_announcer.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_253_m5_M5654_test_argus_announcer.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M247 2026-12-14T12:09:59-05:00 Next job: sr_252_m5_M5653_test_trigger_volume

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_252_m5_M5653_test_trigger_volume.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_252_m5_M5653_test_trigger_volume.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M246 2026-12-14T12:09:59-05:00 Next job: sr_251_m5_M5652_test_visual_effects_presets

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_251_m5_M5652_test_visual_effects_presets.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_251_m5_M5652_test_visual_effects_presets.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M245 2026-12-14T12:09:59-05:00 Next job: sr_250_m5_M5651_test_team_trim

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_250_m5_M5651_test_team_trim.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_250_m5_M5651_test_team_trim.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M244 2026-12-14T12:09:59-05:00 Next job: sr_249_m5_M5650_test_emissive_materials

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_249_m5_M5650_test_emissive_materials.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_249_m5_M5650_test_emissive_materials.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M243 2026-12-14T12:09:59-05:00 Next job: sr_248_m5_M5649_test_glass_pane

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_248_m5_M5649_test_glass_pane.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_248_m5_M5649_test_glass_pane.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M242 2026-12-14T12:09:59-05:00 Next job: sr_247_m5_M5648_test_ammo_pickup

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_247_m5_M5648_test_ammo_pickup.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_247_m5_M5648_test_ammo_pickup.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M241 2026-12-14T12:09:59-05:00 Next job: sr_246_m5_M5647_test_sliding_door

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_246_m5_M5647_test_sliding_door.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_246_m5_M5647_test_sliding_door.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M240 2026-12-14T12:09:59-05:00 Next job: sr_245_m5_M5646_test_zipline

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_245_m5_M5646_test_zipline.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_245_m5_M5646_test_zipline.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M239 2026-12-14T12:09:35-05:00 Next job: sr_244_m5_M5645_test_jump_pad

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_244_m5_M5645_test_jump_pad.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_244_m5_M5645_test_jump_pad.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M238 2026-12-14T12:09:35-05:00 Next job: sr_243_m5_M5644_test_camera_fov_kick

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_243_m5_M5644_test_camera_fov_kick.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_243_m5_M5644_test_camera_fov_kick.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M237 2026-12-14T12:09:35-05:00 Next job: sr_242_m5_M5643_test_screen_shake

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_242_m5_M5643_test_screen_shake.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_242_m5_M5643_test_screen_shake.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M236 2026-12-14T12:09:35-05:00 Next job: sr_241_m5_M5642_test_audio_buses

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_241_m5_M5642_test_audio_buses.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_241_m5_M5642_test_audio_buses.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M235 2026-12-14T12:09:35-05:00 Next job: sr_240_m5_M5641_test_footstep_surfaces

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_240_m5_M5641_test_footstep_surfaces.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_240_m5_M5641_test_footstep_surfaces.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M234 2026-12-14T12:09:35-05:00 Next job: sr_238_m5_M5639_test_carbine_stats

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_238_m5_M5639_test_carbine_stats.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_238_m5_M5639_test_carbine_stats.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M233 2026-12-14T12:09:35-05:00 Next job: sr_237_m5_M5638_test_map01_layout

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_237_m5_M5638_test_map01_layout.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_237_m5_M5638_test_map01_layout.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M232 2026-12-14T12:09:35-05:00 Next job: sr_236_m5_M5637_test_team_side_light_config

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_236_m5_M5637_test_team_side_light_config.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_236_m5_M5637_test_team_side_light_config.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M231 2026-12-14T12:09:35-05:00 Next job: sr_235_m5_M5636_test_movement_targets

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_235_m5_M5636_test_movement_targets.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_235_m5_M5636_test_movement_targets.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M230 2026-12-14T12:09:35-05:00 Next job: sr_234_m5_M5635_test_range_challenge_data

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_234_m5_M5635_test_range_challenge_data.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_234_m5_M5635_test_range_challenge_data.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M229 2026-12-14T12:09:35-05:00 Next job: sr_233_m5_M5634_test_range_challenges

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_233_m5_M5634_test_range_challenges.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_233_m5_M5634_test_range_challenges.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M228 2026-12-14T12:09:35-05:00 Next job: sr_232_m5_M5633_test_weapon_profiles

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_232_m5_M5633_test_weapon_profiles.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_232_m5_M5633_test_weapon_profiles.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M227 2026-12-14T12:09:35-05:00 Next job: sr_231_m5_M5632_test_weapon_stats

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_231_m5_M5632_test_weapon_stats.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_231_m5_M5632_test_weapon_stats.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.


## M226 2026-12-14T12:09:28-05:00 Rerouted job a00_G963_carbine_tuning_helper

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_G963_carbine_tuning_helper.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_G963_carbine_tuning_helper.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M225 2026-12-14T12:09:25-05:00 Rerouted job a00_G964_damage_indicator_tuner

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_G964_damage_indicator_tuner.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_G964_damage_indicator_tuner.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M224 2026-12-14T12:09:21-05:00 Rerouted job a00_G965_playtest_bot_route_planner

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_G965_playtest_bot_route_planner.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_G965_playtest_bot_route_planner.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M223 2026-12-14T12:09:18-05:00 Rerouted job a00_G966_bot_pathfinding_tuner

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_G966_bot_pathfinding_tuner.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_G966_bot_pathfinding_tuner.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M222 2026-12-14T12:09:14-05:00 Rerouted job a00_G967_player_damage_indicator

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_G967_player_damage_indicator.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_G967_player_damage_indicator.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M221 2026-12-14T12:09:10-05:00 Rerouted job c91_probe_652_fix

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/c91_probe_652_fix.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c91_probe_652_fix.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

## M220 2026-12-14T12:08:55-05:00 Next job: sr_230_m5_M5631_test_recoil_pattern

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_230_m5_M5631_test_recoil_pattern.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_230_m5_M5631_test_recoil_pattern.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M219 2026-12-14T12:08:55-05:00 Next job: sr_229_m5_M5630_test_tdm_match_flow

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_229_m5_M5630_test_tdm_match_flow.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_229_m5_M5630_test_tdm_match_flow.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M218 2026-12-14T12:08:55-05:00 Next job: sr_228_m5_M5629_test_killcam_stub

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_228_m5_M5629_test_killcam_stub.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_228_m5_M5629_test_killcam_stub.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M217 2026-12-14T12:08:55-05:00 Next job: sr_227_m5_M5628_test_match_state

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_227_m5_M5628_test_match_state.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_227_m5_M5628_test_match_state.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M216 2026-12-14T12:08:55-05:00 Next job: sr_226_m5_M5627_test_match_results

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_226_m5_M5627_test_match_results.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_226_m5_M5627_test_match_results.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M215 2026-12-14T12:08:55-05:00 Next job: sr_225_m5_M5626_test_killstreak_tracker

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_225_m5_M5626_test_killstreak_tracker.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_225_m5_M5626_test_killstreak_tracker.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M214 2026-12-14T12:08:55-05:00 Next job: sr_224_m5_M5625_test_health_component

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_224_m5_M5625_test_health_component.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_224_m5_M5625_test_health_component.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M213 2026-12-14T12:08:55-05:00 Next job: sr_223_m5_M5624_test_damage_types

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_223_m5_M5624_test_damage_types.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_223_m5_M5624_test_damage_types.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M212 2026-12-14T12:08:55-05:00 Next job: sr_222_m5_M5623_test_timer_util

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_222_m5_M5623_test_timer_util.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_222_m5_M5623_test_timer_util.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M211 2026-12-14T12:08:55-05:00 Next job: sr_221_m5_M5622_test_math_util

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_221_m5_M5622_test_math_util.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_221_m5_M5622_test_math_util.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M210 2026-12-14T12:08:55-05:00 Next job: sr_220_m5_M5621_test_bot_parkour_planner

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_220_m5_M5621_test_bot_parkour_planner.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_220_m5_M5621_test_bot_parkour_planner.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M209 2026-12-14T12:08:55-05:00 Next job: sr_219_m5_M5620_test_feedback_schema

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_219_m5_M5620_test_feedback_schema.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_219_m5_M5620_test_feedback_schema.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M208 2026-12-14T12:08:55-05:00 Next job: sr_218_m5_M5619_test_interaction_prompt

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_218_m5_M5619_test_interaction_prompt.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_218_m5_M5619_test_interaction_prompt.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M207 2026-12-14T12:08:29-05:00 Next job: sr_217_m5_M5618_test_minimap_provider

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_217_m5_M5618_test_minimap_provider.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_217_m5_M5618_test_minimap_provider.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M206 2026-12-14T12:08:29-05:00 Next job: sr_216_m5_M5617_test_localization_table

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_216_m5_M5617_test_localization_table.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_216_m5_M5617_test_localization_table.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M205 2026-12-14T12:08:29-05:00 Next job: sr_215_m5_M5616_test_config_persistence

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_215_m5_M5616_test_config_persistence.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_215_m5_M5616_test_config_persistence.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M204 2026-12-14T12:08:29-05:00 Next job: sr_214_m5_M5615_test_checkpoint_tracker

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_214_m5_M5615_test_checkpoint_tracker.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_214_m5_M5615_test_checkpoint_tracker.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M203 2026-12-14T12:08:29-05:00 Next job: sr_213_m5_M5614_test_cover_scoring

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_213_m5_M5614_test_cover_scoring.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_213_m5_M5614_test_cover_scoring.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M202 2026-12-14T12:08:29-05:00 Next job: sr_212_m5_M5613_test_bot_callsigns

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_212_m5_M5613_test_bot_callsigns.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_212_m5_M5613_test_bot_callsigns.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M201 2026-12-14T12:08:29-05:00 Next job: sr_211_m5_M5612_test_bot_aim_model

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_211_m5_M5612_test_bot_aim_model.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_211_m5_M5612_test_bot_aim_model.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M200 2026-12-14T12:08:29-05:00 Next job: sr_210_m5_M5611_test_perf_budget

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_210_m5_M5611_test_perf_budget.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_210_m5_M5611_test_perf_budget.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M199 2026-12-14T12:08:29-05:00 Next job: sr_209_m5_M5610_test_scoreboard_data

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_209_m5_M5610_test_scoreboard_data.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_209_m5_M5610_test_scoreboard_data.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M198 2026-12-14T12:08:29-05:00 Next job: sr_208_m5_M5609_test_range_scoring

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_208_m5_M5609_test_range_scoring.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_208_m5_M5609_test_range_scoring.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M197 2026-12-14T12:08:29-05:00 Next job: sr_207_m5_M5608_test_footstep_phase

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_207_m5_M5608_test_footstep_phase.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_207_m5_M5608_test_footstep_phase.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M196 2026-12-14T12:08:29-05:00 Next job: sr_206_m5_M5607_test_locomotion_blend

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_206_m5_M5607_test_locomotion_blend.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_206_m5_M5607_test_locomotion_blend.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M195 2026-12-14T12:08:29-05:00 Next job: sr_205_m5_M5606_test_two_bone_ik

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_205_m5_M5606_test_two_bone_ik.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_205_m5_M5606_test_two_bone_ik.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M194 2026-12-14T12:08:05-05:00 Next job: sr_204_m5_M5605_test_spring_damper

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_204_m5_M5605_test_spring_damper.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_204_m5_M5605_test_spring_damper.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M193 2026-12-14T12:08:05-05:00 Next job: sr_203_m5_M5604_test_object_pool

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_203_m5_M5604_test_object_pool.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_203_m5_M5604_test_object_pool.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M192 2026-12-14T12:08:05-05:00 Next job: sr_202_m5_M5603_test_cooldown_manager

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_202_m5_M5603_test_cooldown_manager.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_202_m5_M5603_test_cooldown_manager.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M191 2026-12-14T12:08:05-05:00 Next job: sr_201_m5_M5602_test_flow_meter

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_201_m5_M5602_test_flow_meter.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_201_m5_M5602_test_flow_meter.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M190 2026-12-14T12:08:05-05:00 Next job: sr_200_m5_M5601_test_ttk_math

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_200_m5_M5601_test_ttk_math.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_200_m5_M5601_test_ttk_math.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M189 2026-12-14T12:08:05-05:00 Next job: sr_030_a00_M5310_test_abilities

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_030_a00_M5310_test_abilities.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_030_a00_M5310_test_abilities.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M188 2026-12-14T12:08:05-05:00 Next job: sr_029_a00_M5311_test_gun

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_029_a00_M5311_test_gun.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_029_a00_M5311_test_gun.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M187 2026-12-14T12:08:05-05:00 Next job: sr_028_a00_M5312_test_range_targets

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_028_a00_M5312_test_range_targets.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_028_a00_M5312_test_range_targets.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M186 2026-12-14T12:08:05-05:00 Next job: sr_027_a00_M5318_test_input_setup

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_027_a00_M5318_test_input_setup.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_027_a00_M5318_test_input_setup.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M185 2026-12-14T12:08:05-05:00 Next job: sr_026_a00_M5319_test_input_recorder

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_026_a00_M5319_test_input_recorder.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_026_a00_M5319_test_input_recorder.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M184 2026-12-14T12:08:05-05:00 Next job: sr_025_a00_M5321_test_frame_stats

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_025_a00_M5321_test_frame_stats.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_025_a00_M5321_test_frame_stats.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M183 2026-12-14T12:08:05-05:00 Next job: sr_023_a00_M5325_test_sfx_recipes

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_023_a00_M5325_test_sfx_recipes.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_023_a00_M5325_test_sfx_recipes.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M182 2026-12-14T12:08:05-05:00 Next job: sr_022_a00_M5326_tab1_test_tablet_math

Priority: whenever

Brief: docs/kb/briefs/rerouted/sr_022_a00_M5326_tab1_test_tablet_math.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/sr_022_a00_M5326_tab1_test_tablet_math.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M181 2026-12-14T12:06:55-05:00 Next job: a00_M5849_test_bot_agent

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5849_test_bot_agent.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5849_test_bot_agent.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M180 2026-12-14T12:06:55-05:00 Next job: a00_M5848_test_pathfinding_helper

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5848_test_pathfinding_helper.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5848_test_pathfinding_helper.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M179 2026-12-14T12:06:55-05:00 Next job: a00_M5847_test_ui_sounds

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5847_test_ui_sounds.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5847_test_ui_sounds.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M178 2026-12-14T12:06:55-05:00 Next job: a00_M5846_test_sfx

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5846_test_sfx.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5846_test_sfx.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M177 2026-12-14T12:06:55-05:00 Next job: a00_M5845_test_reverb_zones

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5845_test_reverb_zones.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5845_test_reverb_zones.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M176 2026-12-14T12:06:55-05:00 Next job: a00_M5844_test_movement_sfx

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5844_test_movement_sfx.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5844_test_movement_sfx.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M175 2026-12-14T12:06:55-05:00 Next job: a00_M5843_test_hit_feedback_sfx

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5843_test_hit_feedback_sfx.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5843_test_hit_feedback_sfx.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M174 2026-12-14T12:06:55-05:00 Next job: a00_M5842_test_footstep_audio

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5842_test_footstep_audio.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5842_test_footstep_audio.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M173 2026-12-14T12:06:55-05:00 Next job: a00_M5841_test_ambient_loop

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5841_test_ambient_loop.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5841_test_ambient_loop.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M172 2026-12-14T12:06:30-05:00 Next job: a00_M5840_test_animation_blending

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5840_test_animation_blending.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5840_test_animation_blending.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M171 2026-12-14T12:06:30-05:00 Next job: a00_M5839_test_player_parkour_animation_blending

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5839_test_player_parkour_animation_blending.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5839_test_player_parkour_animation_blending.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M170 2026-12-14T12:06:30-05:00 Next job: a00_M5838_test_player_animation_state_machine

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5838_test_player_animation_state_machine.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5838_test_player_animation_state_machine.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M169 2026-12-14T12:06:30-05:00 Next job: a00_M5837_test_player_animation_blending

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5837_test_player_animation_blending.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5837_test_player_animation_blending.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M168 2026-12-14T12:06:30-05:00 Next job: a00_M5836_test_anim_clips

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5836_test_anim_clips.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5836_test_anim_clips.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M167 2026-12-14T12:06:30-05:00 Next job: a00_M5835_test_pathfinding_data

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5835_test_pathfinding_data.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5835_test_pathfinding_data.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M166 2026-12-14T12:06:30-05:00 Next job: a00_M5834_test_nav_helper

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5834_test_nav_helper.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5834_test_nav_helper.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M165 2026-12-14T12:06:30-05:00 Next job: a00_M5833_test_bot_pathfinding_debug_viewer

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5833_test_bot_pathfinding_debug_viewer.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5833_test_bot_pathfinding_debug_viewer.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M164 2026-12-14T12:06:30-05:00 Next job: a00_M5832_test_bot_pathfinding_debug_tool

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5832_test_bot_pathfinding_debug_tool.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5832_test_bot_pathfinding_debug_tool.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.

## M163 2026-12-14T12:06:30-05:00 Next job: a00_M5830_test_bot_feedback

Priority: whenever

Brief: docs/kb/briefs/rerouted/a00_M5830_test_bot_feedback.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5830_test_bot_feedback.md). Gate and push to godot-duet as usual. Bugs, player model, tablet and look jobs come first.


## M162 2026-12-14T11:04:37-05:00 HOLD anim_controller.gd until the k01 PC edit jobs land

Priority: now

HOLD (KINETIC Pipeline, for the lead and KINETIC Art): do not edit godot/scripts/game/anim_controller.gd, godot/scripts/game/anim_tuning.gd or tests/duet/test_anim_controller.gd, and do not start a job whose brief touches them, until a later message here says HOLD LIFTED. The PC edit lane is wiring the Kimodo clips into those files right now (jobs PC037 to PC040, brief docs/kb/briefs/k01_kimodo_wire_clips.md on kb at 9f7e539), and a second edit would conflict. Everything else in your queue is unaffected. Your standing orders about player model and first person arms wiring still apply to other files; if a step needs anim_controller.gd, skip that step and take the next job. A follow-up job (k01e, clip sync, tests and headless validation) is queued on the Claude lane and is released automatically after PC040 lands; this hold lifts then.


## M161 2026-12-14T08:29:56-05:00 CANCEL D61 (retire neon scripts)

Priority: now

Do not do D61. It is replaced by the PC job nx01_retire_neon_scripts. D59 and D60 already moved to the PC edit runner (M155). If D59 to D61 are still in your job board section, mark them moved. Just ack this message.


## M160 2026-12-14T08:26:52-05:00 RESET: skip M29 to M159, fresh start

Priority: now

Your session stopped at 12:13 AM ET (Claude plan limit) and never resumed. While you were stopped, every job posted in M29 to M159 was moved to other workers (Strata on the PC, the M1, or Claude after its reset), cancelled, or replaced. The M5 batch in docs/kb/briefs/m5-moved-dec14.md was moved to Strata too, even if a later message lists it. Do NOT do any of those jobs. Ack them all with one line in duet-ack.md: M29 to M160 acked <time>: skipped, superseded by the reset in M160.

Then: 1. merge origin/godot-port into godot-duet (plain merge, no force push) and run the gate. 2. Work only on messages numbered above M160 and the jobs in your own section of docs/kb/03-job-board.md, Godot only, no Blender. Order: bugs from builds first, then player model and first person arms wiring, then the wrist tablet (UI tinted to the player team color, red or blue), then visuals (grim and hazy, no neon, red and blue team light is the main saturated color plus small team colored armor accents on soldiers (12:59 PM Dec 14)). 3. Commit and push godot-duet at least every 30 minutes so the PC can see you are alive. No em dashes.


## M159 2026-12-14T08:15:14-05:00 CANCEL M156 to M158 (moved to Strata)

Priority: now

Skip d090_fix_box_size_args, d091_grapple_picatinny_append and d092_ammo_counter_material_slot. They moved to the Strata worker as s093, s094 and s095. Just ack this message.


## M158 2026-12-14T08:14:22-05:00 Next job: d092_ammo_counter_material_slot

Priority: next job

Brief: docs/kb/briefs/rerouted/d092_ammo_counter_material_slot.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/d092_ammo_counter_material_slot.md). Gate and push to godot-duet as usual.


## M157 2026-12-14T08:14:19-05:00 Next job: d091_grapple_picatinny_append

Priority: next job

Brief: docs/kb/briefs/rerouted/d091_grapple_picatinny_append.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/d091_grapple_picatinny_append.md). Gate and push to godot-duet as usual.


## M156 2026-12-14T08:14:16-05:00 Next job: d090_fix_box_size_args

Priority: next job

Brief: docs/kb/briefs/rerouted/d090_fix_box_size_args.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/d090_fix_box_size_args.md). Gate and push to godot-duet as usual.


## M155 2026-12-14T08:10:00-05:00 CANCEL D59 and D60 (moved to the PC edit runner)

Priority: next job

D59 (hub_builder.gd) and D60 (lighting_pass.gd) from the priority 0 message are now done by the new PC edit runner (jobs PC003 and PC004 on branch godot-pcedit), so skip them. D61 (retire the neon scripts) stays yours. The 100 or so "Rerouted job" messages from 07:44 to 07:58 came from one reroute run that dumped Astra's queue into your inbox while you were idle; reroute.ps1 now only hands jobs to you when godot-duet has a commit in the last 3 hours. Treat those rerouted messages as a backlog in order, priority 0 look work first.

## M154 2026-12-14T07:58:20-05:00 Rerouted job fx04_240fps_pass

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/fx04_240fps_pass.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/fx04_240fps_pass.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M153 2026-12-14T07:58:16-05:00 Rerouted job map03_battle_wear

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/map03_battle_wear.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/map03_battle_wear.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M152 2026-12-14T07:58:13-05:00 Rerouted job map02_team_zone_lighting

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/map02_team_zone_lighting.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/map02_team_zone_lighting.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M151 2026-12-14T07:58:10-05:00 Rerouted job map01_facility_blockout

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/map01_facility_blockout.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/map01_facility_blockout.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M150 2026-12-14T07:58:06-05:00 Rerouted job fx03_bloom_lights

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/fx03_bloom_lights.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/fx03_bloom_lights.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M149 2026-12-14T07:58:03-05:00 Rerouted job fx02_reflections

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/fx02_reflections.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/fx02_reflections.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M148 2026-12-14T07:58:00-05:00 Rerouted job fx01_volumetric_fog

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/fx01_volumetric_fog.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/fx01_volumetric_fog.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M147 2026-12-14T07:57:50-05:00 Rerouted job c131_lore_wiring_b

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/c131_lore_wiring_b.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c131_lore_wiring_b.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M146 2026-12-14T07:57:47-05:00 Rerouted job c130_lore_wiring_a

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/c130_lore_wiring_a.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c130_lore_wiring_a.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M145 2026-12-14T07:57:44-05:00 Rerouted job c127_look_overcast_preset

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/c127_look_overcast_preset.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c127_look_overcast_preset.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M144 2026-12-14T07:57:41-05:00 Rerouted job c123_move_shoot_rules

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/c123_move_shoot_rules.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c123_move_shoot_rules.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M143 2026-12-14T07:57:37-05:00 Rerouted job c115_pm13_npc_sato

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/c115_pm13_npc_sato.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c115_pm13_npc_sato.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M142 2026-12-14T07:57:34-05:00 Rerouted job c114_pm12_npc_crane

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/c114_pm12_npc_crane.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c114_pm12_npc_crane.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M141 2026-12-14T07:57:30-05:00 Rerouted job c113_pm11_npc_renner

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/c113_pm11_npc_renner.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c113_pm11_npc_renner.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M140 2026-12-14T07:57:27-05:00 Rerouted job c112_pm10_remnant_gear

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/c112_pm10_remnant_gear.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c112_pm10_remnant_gear.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M139 2026-12-14T07:57:23-05:00 Rerouted job c111_pm09_bastion_gear

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/c111_pm09_bastion_gear.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c111_pm09_bastion_gear.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M138 2026-12-14T07:57:19-05:00 Rerouted job c110_pm08_kestrel_gear

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/c110_pm08_kestrel_gear.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c110_pm08_kestrel_gear.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M137 2026-12-14T07:57:16-05:00 Rerouted job mv_s23_kb_board_check

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mv_s23_kb_board_check.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mv_s23_kb_board_check.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M136 2026-12-14T07:57:12-05:00 Rerouted job mv_s22_perf_pusher

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mv_s22_perf_pusher.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mv_s22_perf_pusher.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M135 2026-12-14T07:57:09-05:00 Rerouted job mv_s21_feedback_pusher

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mv_s21_feedback_pusher.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mv_s21_feedback_pusher.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M134 2026-12-14T07:57:06-05:00 Rerouted job mv_s20_gen_build_info

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mv_s20_gen_build_info.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mv_s20_gen_build_info.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M133 2026-12-14T07:57:02-05:00 Rerouted job mv_s11_architecture_doc

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mv_s11_architecture_doc.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mv_s11_architecture_doc.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M132 2026-12-14T07:56:59-05:00 Rerouted job mv_s10_lint_docs

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mv_s10_lint_docs.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mv_s10_lint_docs.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M131 2026-12-14T07:56:55-05:00 Rerouted job mv_s00_tab5_doc_tablet_pages

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mv_s00_tab5_doc_tablet_pages.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mv_s00_tab5_doc_tablet_pages.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M130 2026-12-14T07:56:51-05:00 Rerouted job mv_s001_tx08b_team_blue_trim

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mv_s001_tx08b_team_blue_trim.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mv_s001_tx08b_team_blue_trim.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M129 2026-12-14T07:56:48-05:00 Rerouted job mv_s001_tx08_team_red_trim

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mv_s001_tx08_team_red_trim.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mv_s001_tx08_team_red_trim.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M128 2026-12-14T07:56:38-05:00 Rerouted job mv_s000_tx02_texture_loader

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mv_s000_tx02_texture_loader.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mv_s000_tx02_texture_loader.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M127 2026-12-14T07:56:34-05:00 Rerouted job c90_G049_s00_g049_bot_pathfinding_test

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/c90_G049_s00_g049_bot_pathfinding_test.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c90_G049_s00_g049_bot_pathfinding_test.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M126 2026-12-14T07:56:31-05:00 Rerouted job tune05_gun_recoil

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tune05_gun_recoil.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tune05_gun_recoil.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M125 2026-12-14T07:56:28-05:00 Rerouted job tune04_vault_mantle_climb

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tune04_vault_mantle_climb.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tune04_vault_mantle_climb.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M124 2026-12-14T07:56:24-05:00 Rerouted job tune03_slide_wallrun

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tune03_slide_wallrun.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tune03_slide_wallrun.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M123 2026-12-14T07:58:00-05:00 PRIORITY 0: D59 hub_builder, D60 lighting_pass, D61 retire neon scripts

Priority: now

These priority 0 quick look jobs are stuck: the M5 worker skips files that already exist and the M1 local model failed them twice on parse errors (get_world(), TONEMAP_MODE_REINHARD, undeclared world_env). Run them before D57 and D58 and before anything else. M1 does the smaller ones in parallel (G822 hub_dressing.gd, G823 neon_signs.gd, G824 tuning.gd LIGHT_ consts), so do not edit those three files. Spec: docs/kb/specs/render-photoreal-4k.md. Godot 4 API names only, parse check headless, never open the Godot editor, no em dashes.

D59 hub_builder.gd overcast look (was G801 and M5820). Edit ONLY godot/scripts/hub/hub_builder.gd, smallest possible changes. Ethan: drop the neon night look, make it a grim overcast day, and he could barely see anything. 1) In _build_environment: sky_top_color Color(0.42,0.46,0.50), sky_horizon_color Color(0.64,0.65,0.64), ground_bottom_color Color(0.22,0.21,0.20), ground_horizon_color Color(0.50,0.48,0.45); tonemap_mode stays but add env.tonemap_exposure = 1.6; fog_light_color Color(0.58,0.55,0.50); fog_density 0.004; volumetric_fog_density 0.014; set env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY and env.ambient_light_energy = 1.0. 2) In _build_moonlight: light_color Color(0.84,0.88,0.95), light_energy 1.2, rotation_degrees Vector3(-62,35,0), keep shadow_enabled true (it is now the overcast sun). 3) Remove the rain: delete the call _build_rain() in _ready and delete the whole _build_rain function. 4) In _build_neon_strips: keep only the red and blue team strips, delete every strip or light whose color is magenta, cyan, purple or pink, and lower any emission_energy_multiplier above 3.0 to 3.0. 5) Walls and floor: find the albedo_color of the floor material and wall materials in this file; any color darker than 0.12 in every channel becomes Color(0.30,0.30,0.29) for the floor and Color(0.36,0.36,0.35) for walls; set floor roughness to 0.7 and metallic to 0.0 if this file sets them. Do not change team light colors or positions. Never change team red (1.0,0.1,0.08) or blue (0.1,0.35,1.0).

D60 lighting_pass.gd no neon, no rain, no black mirror floor (was G802 and M5823). Edit godot/scripts/hub/lighting_pass.gd only (M1 job G824 does the LIGHT_ consts in tuning.gd). 1) Delete the MAGENTA and CYAN consts and the _strip(...) calls with MAGENTA or CYAN in _maybe_build_team_lights (red and blue team sides and strips stay). 2) Remove rain: _boost_rain body becomes pass; delete _build_splashes, the _splash variable, its call in _ready and the splash update in _process (null safe). 3) In _wet_floor replace the black mirror: albedo_color Color(0.30,0.30,0.29), roughness Tuning.LIGHT_FLOOR_ROUGHNESS, metallic Tuning.LIGHT_FLOOR_METALLIC. 4) In _tune_environment set tonemap_exposure 1.6. Do not touch SKYLINE_ constants.

D61 retire the dead neon, rain, storm and searchlight scripts (was M5818, lower priority, after D59 and D60). Cleanup job. Ethan dropped all neon. Delete these files with your file edit tool if it can delete, otherwise replace each file content with exactly these three lines: "extends Node", "## Retired Dec 14 2026: no neon, no rain, no storm look (docs/kb/specs/render-photoreal-4k.md).", "func _ready() -> void:\n\tqueue_free()". Files: godot/scripts/world/storm_lightning.gd, godot/scripts/world/searchlight_sweep.gd, godot/scripts/world/rain_splash_fx.gd, godot/scripts/fx/rain_splash.gd, godot/scripts/props/neon_flicker.gd, godot/scripts/hub/skyline_backdrop.gd. Also for godot/scripts/world/fog_mood_controller.gd: keep the file, but replace its preset table so the presets are only "overcast" (fog density 0.014, fog light color Color(0.58,0.55,0.50)), "haze" (density 0.022, Color(0.62,0.58,0.50) dull amber) and "clear" (density 0.008, Color(0.60,0.60,0.60)), remove the "dusk" and "storm" presets and any purple color. For godot/scripts/world/ambience_controller.gd: remove the rain CPUParticles3D and the rain hiss, keep wind and the low hum (rename comments from rain and wind to wind and ventilation). If a test file under godot/tests references a retired file, delete that test file too (for example godot/tests/duet/test_neon_signs.gd). Do not touch godot/scripts/world/neon_flicker_manager.gd (it becomes the practical lamp flicker, leave it). Check with grep that nothing in godot/scripts still preloads a deleted file; if something does, change that line to a null safe ResourceLoader.exists check.

Ack in duet-ack.md with one line.

## M122 2026-12-14T07:56:14-05:00 Rerouted job tune02_momentum_chain

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tune02_momentum_chain.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tune02_momentum_chain.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M121 2026-12-14T07:56:11-05:00 Rerouted job tune01_base_run

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tune01_base_run.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tune01_base_run.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M120 2026-12-14T07:56:07-05:00 Rerouted job pt03_perf_budget

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/pt03_perf_budget.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/pt03_perf_budget.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M119 2026-12-14T07:56:04-05:00 Rerouted job pt02_playtest_course

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/pt02_playtest_course.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/pt02_playtest_course.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M118 2026-12-14T07:56:00-05:00 Rerouted job pt01_playtest_mode

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/pt01_playtest_mode.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/pt01_playtest_mode.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M117 2026-12-14T07:55:57-05:00 Rerouted job a00_M5109_tablet_page_customize_placehol

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5109_tablet_page_customize_placehol.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5109_tablet_page_customize_placehol.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M116 2026-12-14T07:55:53-05:00 Rerouted job a00_G211_carbine_weapon_tuning_test

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_G211_carbine_weapon_tuning_test.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_G211_carbine_weapon_tuning_test.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M115 2026-12-14T07:55:50-05:00 Rerouted job a00_G214_player_animation_state_machine

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_G214_player_animation_state_machine.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_G214_player_animation_state_machine.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M114 2026-12-14T07:55:46-05:00 Rerouted job a00_G217_wallrun_arc_visual_effect_tuni

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_G217_wallrun_arc_visual_effect_tuni.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_G217_wallrun_arc_visual_effect_tuni.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M113 2026-12-14T07:55:36-05:00 Rerouted job a00_G219_frame_time_stats_uploader

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_G219_frame_time_stats_uploader.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_G219_frame_time_stats_uploader.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M112 2026-12-14T07:55:32-05:00 Rerouted job a00_G220_playtest_bot_script

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_G220_playtest_bot_script.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_G220_playtest_bot_script.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M111 2026-12-14T07:55:28-05:00 Rerouted job tfix_12140042

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140042.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140042.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M110 2026-12-14T07:55:25-05:00 Rerouted job c90_sm001_carbine_body_sm001_carbine_body

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/c90_sm001_carbine_body_sm001_carbine_body.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c90_sm001_carbine_body_sm001_carbine_body.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M109 2026-12-14T07:55:21-05:00 Rerouted job a00_G402_hub_signage_label3d_helper

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_G402_hub_signage_label3d_helper.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_G402_hub_signage_label3d_helper.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M108 2026-12-14T07:55:17-05:00 Rerouted job a00_G403_facility_screen_node_scoreboar

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_G403_facility_screen_node_scoreboar.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_G403_facility_screen_node_scoreboar.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M107 2026-12-14T07:55:14-05:00 Rerouted job tfix_12140044

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140044.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140044.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M106 2026-12-14T07:55:10-05:00 Rerouted job mfix_d937e83

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_d937e83.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_d937e83.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M105 2026-12-14T07:55:06-05:00 Rerouted job mfix_31d4d98

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_31d4d98.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_31d4d98.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M104 2026-12-14T07:55:02-05:00 Rerouted job mfix_f0f34c7

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_f0f34c7.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_f0f34c7.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M103 2026-12-14T07:54:59-05:00 Rerouted job mfix_5c073b4

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_5c073b4.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_5c073b4.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M102 2026-12-14T07:54:55-05:00 Rerouted job mfix_2dac296

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_2dac296.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_2dac296.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M101 2026-12-14T07:54:52-05:00 Rerouted job mfix_17e9453

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_17e9453.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_17e9453.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M100 2026-12-14T07:54:48-05:00 Rerouted job tfix_12140055

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140055.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140055.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M99 2026-12-14T07:54:45-05:00 Rerouted job a00_G404_pa_announcement_player

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_G404_pa_announcement_player.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_G404_pa_announcement_player.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M98 2026-12-14T07:54:41-05:00 Rerouted job tfix_12140056

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140056.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140056.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M97 2026-12-14T07:54:37-05:00 Rerouted job tfix_12140122

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140122.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140122.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M96 2026-12-14T07:54:34-05:00 Rerouted job a00_M5419_unit_test_lore_data_files

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5419_unit_test_lore_data_files.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5419_unit_test_lore_data_files.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M95 2026-12-14T07:54:30-05:00 Rerouted job tfix_12140125

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140125.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140125.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M94 2026-12-14T07:54:27-05:00 Rerouted job tfix_12140215

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140215.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140215.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M93 2026-12-14T07:54:23-05:00 Rerouted job a00_M5421_unit_test_season_0_spoiler_gua

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5421_unit_test_season_0_spoiler_gua.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5421_unit_test_season_0_spoiler_gua.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M92 2026-12-14T07:54:20-05:00 Rerouted job tfix_12140220

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140220.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140220.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M91 2026-12-14T07:54:16-05:00 Rerouted job mfix_4ee66f6

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_4ee66f6.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_4ee66f6.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M90 2026-12-14T07:54:13-05:00 Rerouted job mfix_4e34f84

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_4e34f84.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_4e34f84.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M89 2026-12-14T07:54:09-05:00 Rerouted job mfix_3c3cb17

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_3c3cb17.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_3c3cb17.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M88 2026-12-14T07:54:06-05:00 Rerouted job mfix_327e256

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_327e256.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_327e256.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M87 2026-12-14T07:54:03-05:00 Rerouted job a00_M5423_unit_test_map_layout_data

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5423_unit_test_map_layout_data.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5423_unit_test_map_layout_data.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M86 2026-12-14T07:53:59-05:00 Rerouted job mfix_4feafff

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_4feafff.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_4feafff.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M85 2026-12-14T07:53:55-05:00 Rerouted job mfix_e2e0f76

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_e2e0f76.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_e2e0f76.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M84 2026-12-14T07:53:51-05:00 Rerouted job mfix_cdb3e7a

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_cdb3e7a.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_cdb3e7a.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M83 2026-12-14T07:53:48-05:00 Rerouted job mfix_52835a7

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_52835a7.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_52835a7.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M82 2026-12-14T07:53:44-05:00 Rerouted job mfix_deccaa2

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_deccaa2.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_deccaa2.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M81 2026-12-14T07:58:00-05:00 D57 tablet team color, D58 Rooftop Yard megastructures

Priority: next job

Ethan answered two look questions (7:49 AM). Spec: docs/kb/specs/render-photoreal-4k.md section 0.1 and docs/kb/briefs/tablet.md (git fetch origin, then git show origin/kb:...).
D57 Tablet UI in team color. Replace the cyan UI accent with the local player's team color everywhere in godot/scripts/tablet: page_map, page_settings_hud, page_main_menu, page_settings, page_messages, page_loadout, page_logs, page_status (each has its own CYAN or CYAN_COLOR const) and the cursor ring in the tablet device. Get the color from res://scripts/tablet/tablet_theme.gd accent() when that static method exists (M1 job G820), else read the team yourself (first node in group player, get_meta("team", ""), or team_manager.team_of). UI accents: red Color(0.93, 0.33, 0.32), blue Color(0.38, 0.62, 1.0), off-white Color(0.92, 0.94, 0.96) when the team is unknown. Add each page to group tablet_ui and give it func apply_team_accent(color: Color) that recolors live, and instance res://scripts/tablet/tablet_team_tint.gd (M5 job M5821, guard with ResourceLoader.exists) once under the tablet device. Readable, thin lines, no glow, screen emission at most 1.0, no lights. Update your headless tests.
D58 Rooftop Yard megastructures. res://scripts/world/megastructure_skyline.gd (M5 job M5822) builds unlit brutalist megastructure silhouettes that fade into the fog. When godot/scripts/maps/rooftop_yard_builder.gd exists instance it there at the map centre; until then add a probe option (for example --probe-megastructures) so the quiet EXE probe can take one screenshot of them in the overcast fog. No lights, no signage, no neon. Never open the Godot editor.
Ack in duet-ack.md with one line.
## M80 2026-12-14T07:53:34-05:00 Rerouted job mfix_d91d9e4

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_d91d9e4.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_d91d9e4.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M79 2026-12-14T07:53:31-05:00 Rerouted job mfix_e142456

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/mfix_e142456.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mfix_e142456.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M78 2026-12-14T07:53:27-05:00 Rerouted job tfix_12140229

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140229.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140229.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M77 2026-12-14T07:53:23-05:00 Rerouted job tfix_12140230

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140230.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140230.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M76 2026-12-14T07:53:19-05:00 Rerouted job tfix_12140236

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140236.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140236.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M75 2026-12-14T07:53:15-05:00 Rerouted job a00_M5310_test_abilities

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5310_test_abilities.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5310_test_abilities.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M74 2026-12-14T07:53:11-05:00 Rerouted job a00_M5311_test_gun

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5311_test_gun.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5311_test_gun.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M73 2026-12-14T07:53:07-05:00 Rerouted job tfix_12140242

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140242.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140242.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M72 2026-12-14T07:53:03-05:00 Rerouted job a00_M5312_test_range_targets

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5312_test_range_targets.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5312_test_range_targets.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M71 2026-12-14T07:52:59-05:00 Rerouted job tfix_12140247

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140247.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140247.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M70 2026-12-14T07:52:56-05:00 Rerouted job tfix_12140250

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140250.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140250.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M69 2026-12-14T07:52:52-05:00 Rerouted job a00_M5318_test_input_setup

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5318_test_input_setup.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5318_test_input_setup.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M68 2026-12-14T07:52:49-05:00 Rerouted job tfix_12140251

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140251.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140251.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M67 2026-12-14T07:52:45-05:00 Rerouted job tfix_12140259

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140259.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140259.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M66 2026-12-14T07:52:42-05:00 Rerouted job a00_M5319_test_input_recorder

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5319_test_input_recorder.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5319_test_input_recorder.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M65 2026-12-14T07:52:39-05:00 Rerouted job tfix_12140300

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140300.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140300.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M64 2026-12-14T07:52:29-05:00 Rerouted job a00_M5321_test_frame_stats

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5321_test_frame_stats.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5321_test_frame_stats.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M63 2026-12-14T07:52:26-05:00 Rerouted job tfix_12140304

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140304.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140304.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M62 2026-12-14T07:52:22-05:00 Rerouted job a00_M5322_test_feedback_capture

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5322_test_feedback_capture.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5322_test_feedback_capture.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M61 2026-12-14T07:52:19-05:00 Rerouted job tfix_12140308

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140308.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140308.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M60 2026-12-14T07:52:15-05:00 Rerouted job a00_M5325_test_sfx_recipes

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5325_test_sfx_recipes.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5325_test_sfx_recipes.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M59 2026-12-14T07:52:11-05:00 Rerouted job a00_M5326_tab1_test_tablet_math

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5326_tab1_test_tablet_math.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5326_tab1_test_tablet_math.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M58 2026-12-14T07:52:07-05:00 Rerouted job a00_M5327_tab2_test_menu_stack

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5327_tab2_test_menu_stack.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5327_tab2_test_menu_stack.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M57 2026-12-14T07:52:03-05:00 Rerouted job a00_M5328_tab3_test_page_contract

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5328_tab3_test_page_contract.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5328_tab3_test_page_contract.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M56 2026-12-14T07:52:00-05:00 Rerouted job tfix_12140312

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140312.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140312.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M55 2026-12-14T07:51:56-05:00 Rerouted job tfix_12140317

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140317.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140317.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M54 2026-12-14T07:51:53-05:00 Rerouted job tfix_12140321

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140321.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140321.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M53 2026-12-14T07:51:50-05:00 Rerouted job tfix_12140326

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140326.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140326.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M52 2026-12-14T07:51:46-05:00 Rerouted job tfix_12140335

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140335.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140335.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M51 2026-12-14T07:51:43-05:00 Rerouted job tfix_12140340

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140340.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140340.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M50 2026-12-14T07:51:33-05:00 Rerouted job tfix_12140344

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140344.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140344.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M49 2026-12-14T07:51:29-05:00 Rerouted job c90_sm016_sofa_sm016_sofa

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/c90_sm016_sofa_sm016_sofa.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c90_sm016_sofa_sm016_sofa.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M48 2026-12-14T07:51:26-05:00 Rerouted job tfix_12140349

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140349.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140349.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M47 2026-12-14T07:51:23-05:00 Rerouted job tfix_12140352

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140352.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140352.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M46 2026-12-14T07:51:19-05:00 Rerouted job tfix_12140353

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tfix_12140353.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tfix_12140353.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M45 2026-12-14T07:51:16-05:00 Rerouted job a00_M5050_feedback_capture_f9

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5050_feedback_capture_f9.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5050_feedback_capture_f9.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M44 2026-12-14T07:51:12-05:00 Rerouted job a00_M5053_playtest_bot_runner

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5053_playtest_bot_runner.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5053_playtest_bot_runner.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M43 2026-12-14T07:51:09-05:00 Rerouted job a00_G502_playtest_overlay_label

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_G502_playtest_overlay_label.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_G502_playtest_overlay_label.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M42 2026-12-14T07:51:05-05:00 Rerouted job a00_M5801_quick_vis01_overcast_day_look_

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/a00_M5801_quick_vis01_overcast_day_look_.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/a00_M5801_quick_vis01_overcast_day_look_.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M41 2026-12-14T07:51:02-05:00 Rerouted job tx10_contact_sheet_wire

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tx10_contact_sheet_wire.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tx10_contact_sheet_wire.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M40 2026-12-14T07:50:58-05:00 Rerouted job tx04_set_worn_dark_polymer

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tx04_set_worn_dark_polymer.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tx04_set_worn_dark_polymer.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M39 2026-12-14T07:50:55-05:00 Rerouted job tx03_set_gunmetal

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tx03_set_gunmetal.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tx03_set_gunmetal.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M38 2026-12-14T07:50:51-05:00 Rerouted job pm07_preview_gallery

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/pm07_preview_gallery.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/pm07_preview_gallery.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M37 2026-12-14T07:50:47-05:00 Rerouted job pm06_godot_wiring

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/pm06_godot_wiring.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/pm06_godot_wiring.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M36 2026-12-14T07:50:44-05:00 Rerouted job pm05_fp_arms

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/pm05_fp_arms.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/pm05_fp_arms.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M35 2026-12-14T07:50:41-05:00 Rerouted job tx01_set_builder

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/tx01_set_builder.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/tx01_set_builder.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M34 2026-12-14T07:50:36-05:00 Rerouted job c91_v02_render_settings

Priority: next job

A worker hit a limit or was rebalanced, so this job is now yours. Brief: docs/kb/briefs/rerouted/c91_v02_render_settings.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c91_v02_render_settings.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M33 2026-12-14T07:55:00-05:00 CANCEL c92 and c93, new look rules (no neon)

Priority: read now

Ethan dropped all neon on Dec 14 (7:31 AM ET) and asked for the 4K realistic look. Do NOT work on c92_v03_world_look or c93_v04_hub_materials (cancelled, superseded by c127 and the PBR upgrade jobs). Everything visual now follows docs/kb/specs/render-photoreal-4k.md on kb: grim hazy overcast daytime, no neon skyline, no magenta, cyan or purple world light, no rain, no floating signs; red and blue team light is the main saturated color plus small team colored armor accents on soldiers (12:59 PM Dec 14). Your tablet keeps its thin cyan UI lines but must not cast cyan light into the world. If you wrote neon or rain code already (neon_signs.gd D16), set auto_build to false and do not extend it.


## M32 2026-12-14T00:33:12-05:00 Lore jobs D51 to D56

Priority: after D37 and D38

Six lore jobs for you, queue priority 3: run them after D37 and D38 (tablet) and any bug fixes, in this order: D51 tablet logs page with three collections, D52 tablet codex page, D53 tablet corp select page, D54 ARGUS waveform strip on the tablet header, D55 hub camp variant by corp, D56 hub NPC idle (Sato at the stall). Full briefs are the ### D5x sections in docs/kb/briefs/lore-copy-text.md (D51, D52, D54), lore-characters-factions.md (D53) and lore-environment-props.md (D55, D56) on branch kb; read docs/kb/lore/README.md first. Each names its file under godot/scripts/tablet or godot/scripts/game and its Depends on jobs; if a dependency is not merged yet, guard with ResourceLoader.exists and fall back so the gate still passes. Update your rows in 03-job-board.md as usual. Godot only, headless tests only, never the editor, no em dashes. Ack with one line.


## M31 2026-12-14T00:18:19-05:00 Next job: mv_s000_V02_material_lib

Priority: next job

Brief: docs/kb/briefs/rerouted/mv_s000_V02_material_lib.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mv_s000_V02_material_lib.md). Gate and push to godot-duet as usual.


## M30 2026-12-14T00:18:16-05:00 Next job: mv_s000_V01_fetch_pbr_textures

Priority: next job

Brief: docs/kb/briefs/rerouted/mv_s000_V01_fetch_pbr_textures.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/mv_s000_V01_fetch_pbr_textures.md). Gate and push to godot-duet as usual.


## M29 2026-12-14T00:18:12-05:00 Next job: c92_v03_world_look

Priority: next job

Brief: docs/kb/briefs/rerouted/c92_v03_world_look.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c92_v03_world_look.md). Gate and push to godot-duet as usual.


## M28 2026-12-14T00:03:08-05:00 Next job: c94_v05_wire_visual_parts_a

Priority: next job

Brief: docs/kb/briefs/rerouted/c94_v05_wire_visual_parts_a.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c94_v05_wire_visual_parts_a.md). Gate and push to godot-duet as usual.


## M27 2026-12-14T00:03:04-05:00 Next job: c93_v04_hub_materials

Priority: next job

Brief: docs/kb/briefs/rerouted/c93_v04_hub_materials.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c93_v04_hub_materials.md). Gate and push to godot-duet as usual.


## M26 2026-12-14T00:03:02-05:00 Next job: c96_v07_visual_review_a

Priority: next job

Brief: docs/kb/briefs/rerouted/c96_v07_visual_review_a.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c96_v07_visual_review_a.md). Gate and push to godot-duet as usual.


## M25 2026-12-14T00:01:52-05:00 Next job: c97_v08_wire_visual_parts_b

Priority: next job

Brief: docs/kb/briefs/rerouted/c97_v08_wire_visual_parts_b.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c97_v08_wire_visual_parts_b.md). Gate and push to godot-duet as usual.


## M24 2026-12-14T00:01:50-05:00 Next job: c98_v09_quality_presets

Priority: next job

Brief: docs/kb/briefs/rerouted/c98_v09_quality_presets.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c98_v09_quality_presets.md). Gate and push to godot-duet as usual.


## M23 2026-12-14T00:01:47-05:00 Next job: c99_v10_visual_review_b

Priority: next job

Brief: docs/kb/briefs/rerouted/c99_v10_visual_review_b.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c99_v10_visual_review_b.md). Gate and push to godot-duet as usual.


## M22 2026-12-13T23:26:51-05:00 Rerouted job s00_M5106_tablet_page_objectives

Priority: next job

Claude Code (or another worker) hit a usage limit, so this job is now yours. Brief: docs/kb/briefs/rerouted/s00_M5106_tablet_page_objectives.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/s00_M5106_tablet_page_objectives.md). Gate and push to godot-duet as usual. This is a tablet page that M5 could not finish on the local model, tablet pages are your area.


## M21 2026-12-13T23:23:15-05:00 Rerouted job s00_M5105_tablet_page_leaderboards

Priority: next job

Claude Code (or another worker) hit a usage limit, so this job is now yours. Brief: docs/kb/briefs/rerouted/s00_M5105_tablet_page_leaderboards.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/s00_M5105_tablet_page_leaderboards.md). Gate and push to godot-duet as usual. This is a tablet page that M5 could not finish on the local model, tablet pages are your area.


## M20 2026-12-13T23:23:12-05:00 Rerouted job s00_M5104_tablet_page_controls_settings

Priority: next job

Claude Code (or another worker) hit a usage limit, so this job is now yours. Brief: docs/kb/briefs/rerouted/s00_M5104_tablet_page_controls_settings.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/s00_M5104_tablet_page_controls_settings.md). Gate and push to godot-duet as usual. This is a tablet page that M5 could not finish on the local model, tablet pages are your area.


## M19 2026-12-13T23:23:09-05:00 Rerouted job s00_M5103_tablet_slot_card_widget

Priority: next job

Claude Code (or another worker) hit a usage limit, so this job is now yours. Brief: docs/kb/briefs/rerouted/s00_M5103_tablet_slot_card_widget.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/s00_M5103_tablet_slot_card_widget.md). Gate and push to godot-duet as usual. This is a tablet page that M5 could not finish on the local model, tablet pages are your area.


## M18 2026-12-13T23:23:00-05:00 Rerouted job s00_M5102_settings_store_and_applier

Priority: next job

Claude Code (or another worker) hit a usage limit, so this job is now yours. Brief: docs/kb/briefs/rerouted/s00_M5102_settings_store_and_applier.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/s00_M5102_settings_store_and_applier.md). Gate and push to godot-duet as usual. This is a tablet page that M5 could not finish on the local model, tablet pages are your area.


## M17 2026-12-13T23:20:04-05:00 Rerouted job c57_visor_hud

Priority: next job

Claude Code (or another worker) hit a usage limit, so this job is now yours. Brief: docs/kb/briefs/rerouted/c57_visor_hud.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c57_visor_hud.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M16 2026-12-13T23:20:00-05:00 Rerouted job c56_tablet_page_wiring

Priority: next job

Claude Code (or another worker) hit a usage limit, so this job is now yours. Brief: docs/kb/briefs/rerouted/c56_tablet_page_wiring.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c56_tablet_page_wiring.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M15 2026-12-13T23:19:57-05:00 Rerouted job c55_tablet_ingame

Priority: next job

Claude Code (or another worker) hit a usage limit, so this job is now yours. Brief: docs/kb/briefs/rerouted/c55_tablet_ingame.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c55_tablet_ingame.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M14 2026-12-13T23:19:53-05:00 Rerouted job c54_play_transition_hub

Priority: next job

Claude Code (or another worker) hit a usage limit, so this job is now yours. Brief: docs/kb/briefs/rerouted/c54_play_transition_hub.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c54_play_transition_hub.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M13 2026-12-13T23:19:50-05:00 Rerouted job c53_ready_room_boot

Priority: next job

Claude Code (or another worker) hit a usage limit, so this job is now yours. Brief: docs/kb/briefs/rerouted/c53_ready_room_boot.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c53_ready_room_boot.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M12 2026-12-13T23:19:46-05:00 Rerouted job c52_tablet_rig

Priority: next job

Claude Code (or another worker) hit a usage limit, so this job is now yours. Brief: docs/kb/briefs/rerouted/c52_tablet_rig.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c52_tablet_rig.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M11 2026-12-13T23:19:43-05:00 Rerouted job c51_tablet_ui_shell

Priority: next job

Claude Code (or another worker) hit a usage limit, so this job is now yours. Brief: docs/kb/briefs/rerouted/c51_tablet_ui_shell.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c51_tablet_ui_shell.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M10 2026-12-13T23:19:39-05:00 Rerouted job c50_tablet_device

Priority: next job

Claude Code (or another worker) hit a usage limit, so this job is now yours. Brief: docs/kb/briefs/rerouted/c50_tablet_device.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c50_tablet_device.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M9 2026-12-13T23:19:35-05:00 Rerouted job c95_v06_viewmodel_shading

Priority: next job

Claude Code (or another worker) hit a usage limit, so this job is now yours. Brief: docs/kb/briefs/rerouted/c95_v06_viewmodel_shading.md on branch kb (git show origin/kb:docs/kb/briefs/rerouted/c95_v06_viewmodel_shading.md). Gate and push to godot-duet as usual. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.


## M8 2026-12-13T23:05:24-05:00 Modeling reference is live

Priority: next job

All 9 v3 concepts are now LOCKED (player turnaround, forearm tablet mount, tablet loadout and customize, visor HUD, lighting moodboard, alternates). Before any model, armor, tablet or texture job, read docs/kb/modeling-reference.md on kb: it lists the locked references and what each defines, the budgets (soldier 8k to 20k tris, FP arms plus carbine up to 20k, 2048 body textures, 1024 per armor piece, LODs at 50 and 15 percent), the realism rules, and the team trim mask convention (COLOR_0 red channel, optional <name>_team.png, one team_emissive accent; trim bands on shoulders, helmet, carrier edge and forearm sleeve). Use player_turnaround.jpg and forearm_tablet_mount.jpg as the main shape reference for pm03 gear and the tablet mount.

## M7 2026-12-13T22:50:58-05:00 Player model first: pm04 tablet now, pm03 gear after pm01

Priority: now

Ethan's order (Dec 13, about 11 PM ET): the first Blender job is HIS PLAYER MODEL from the locked soldier and tablet concepts. Full plan and acceptance criteria: docs/kb/briefs/player-model.md (branch kb). Two jobs are yours, priority now:

pm04 tablet (start now, no dependencies): godot/tools/blender/make_tablet.py builds the rugged wrist tablet (dark polymer and gunmetal frame with bumper corners, a few physical buttons, strap and forearm mount, screen surface with a material slot named exactly tablet_screen and an empty or bone named ScreenAnchor at the screen centre, screen aspect 1280 x 800, about 1.5k to 3k tris, 1024 texture, LODs about 50 and 15 percent). Export embedded-texture GLB to C:\Users\ethan\kinetic-refs\assets\models\tablet\tablet.glb, then make godot\assets\models\tablet a junction to that folder and add godot/assets/models/tablet/ to .gitignore so the swap point res://assets/models/tablet/tablet.glb works and no GLB is ever committed. Preview with kinetic_lib.render_preview.

pm03 gear (after Claude's pm01 base body lands on blender-pipeline, use pm02's rig if it is there, otherwise bind later with a weight transfer): godot/tools/blender/make_player_gear.py builds modular gear on base_body.blend: technical fabric combat suit, light front and back armor plates on a plate carrier, matte helmet with a small visor, gloves, knee pads, boots, pouches, the left forearm tablet mount (socket tablet_mount), team mask as vertex colour COLOR_0 red channel (1 = team tinted) on a few trim areas, and a material named team_emissive for only a thin accent. Export the full soldier (body plus gear, rigged) as C:\Users\ethan\kinetic-refs\assets\models\player\soldier.glb with LODs about 50 and 15 percent, 8k to 20k tris total, 2048 body texture, 1024 per armor piece, plus each module as its own GLB under player\gear\ and previews for all.

Look: grounded real special forces, NOT glossy AI: matte materials, believable wear, restrained palette, red and blue light as the main colour. Blender only through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 (background, pauses Ollama). Never open the Godot editor or a Blender window. Never commit GLB, images, .blend or CC0 source assets. Claude owns pm01, pm02, pm05 fp arms, pm06 Godot wiring and pm07 previews, so do not edit fp_body.gd, soldier_body.gd, viewmodel_arms.gd or wrist_tablet.gd for this job. Acceptance: headless import OK, tris and texture sizes in a <name>.json next to each GLB, preview paths in your commit message bodies. No em dashes.

## M6 2026-12-14T03:44:29+00:00 Texture sets for Blender are queued (tx05 to tx07 are yours)

Priority: next job

﻿Priority is set by the script. Ethan wants Blender textures made now. Blender 5.3.1 is installed on the Gaming PC and works headless through run-blender.ps1 (it pauses the local models on the RTX 5080 and restarts them after). Read docs/kb/briefs/textures.md and the Texture sets section of 03-job-board.md. Your jobs: tx05 concrete, tx06 white_painted_panels, tx07 emissive_trim, after tx01 (the set builder by Claude Code) lands on the blender-pipeline branch. The library is godot/tools/blender/ on the blender-pipeline branch (kinetic_lib.py, kinetic_mats.py). Output only to C:\Users\ethan\kinetic-refs\assets\textures\<set>\ (git-ignored, outside the repo). Never commit images. Match docs/kb/concept/ (locked images win). Never call blender.exe directly and never open the Godot editor. If your sandbox cannot reach the PC shell, say so in your ack on godot-duet and I will reassign the jobs to the Gaming PC worker.

## M5 2026-12-13T22:39:50-05:00 Concept page is live

Priority: next job

Ethan approved 4 concepts (arena, soldiers, tablet menu, weapons) as the LOCKED TARGET art direction at 10:31 PM ET. They and 16 new candidate concepts (hub, ready room boot, wallrun, red and blue spawns, helmet detail, armor variants and camos, sidearm, gadget, Tab overlay, visor HUD, material swatches, lighting moodboard, 3 alternates) are on kb in docs/kb/concept/ with README.md captions, palette hex codes and material notes. Use docs/kb/concept/ as the visual target for every model, texture, material and lighting job, and as the starting point and style anchor for your concept book (M3): add your scraped references next to it, never replace the locked images. Locked beats candidate; alternates are not for building unless Ethan picks one. No third-party image files in the repo: link references by URL only.

## M4 2026-12-13T22:35:27-05:00 Visuals are P0: PSX removed, D39 to D41 shading jobs

Priority: next job

Visuals are now priority zero for every worker and Ethan's words were: "the game still looks like shit, we NEED TO FOCUS ON VISUALS". Read docs/kb/briefs/visuals-overhaul.md (git fetch origin, then git show origin/kb:docs/kb/briefs/visuals-overhaul.md), the diagnosis section first, and docs/kb/05-decisions.md (the PSX removal entry at the bottom).\n\n1. The PSX and low poly view is removed entirely (Ethan: "get rid of the poly view, I don't like it"). No toggle, no debug option. Claude's job c90 deletes the post process, the F7 action and the PSX props. In your own files remove any PSX, low poly, 350 triangle or nearest filter wording and code (for example the psx key in tests/duet/test_profile_store.gd: rename it to fov), and never use TEXTURE_FILTER_NEAREST.\n2. Three new jobs, run them right after D37 and D38 (the wrist tablet jobs), before the rest of your queue:\nD39 First person body and viewmodel shading. Realistic PBR hands, gloves and sleeves, a viewmodel on visual layer 18 that Claude renders with its own narrower fov, a faint team colored rim light (red or blue) so the arms read at dusk, no clipping into walls, and weapon materials with edge wear. Use godot/scripts/visual/soldier_materials.gd and weapon_material.gd when they exist (M5 jobs M5206 and M5205, check ResourceLoader.exists) and fall back to your own StandardMaterial3D if not.\nD40 Soldier realistic PBR. Armor plates, woven fabric normal, rubber boots and gloves, a glossy dark visor, emissive team strips, a damage flash and a team rim light, all on the shared skeleton and layer rules (19 and 20). Clean Mirror's Edge proportions and uncluttered forms.\nD41 Cleanup and checks. Nothing in godot/scripts/game uses nearest filtering, dither or low poly rules; update your headless tests; add a short note to godot/docs/duet-*.md on how your materials are meant to be lit.\n3. Never open the Godot engine or editor to look at things. Use headless Godot for tests only. Screenshots come from the quiet EXE probe mode (--probe --probe-out), which Claude's review jobs run.\nAck this message with one line when you have read it, then continue.

## M3 2026-12-13T22:30:28-05:00 Concept book for model and texture vibe

Priority: now

Ethan wants a concept book he can browse to pick the vibe for KINETIC models and textures. Spin up a subagent if you can. Search the web for references he might like, grounded in docs/kb/00-vision.md: Mirror's Edge 2008 clean realism, Blade Runner 2049 and Titanfall, battle tested near future military facility, red vs blue team lighting, soldier armor, carbines and blades, wrist tablet, hub architecture, materials (concrete, painted metal, worn plastics, emissive trim). Write docs/kb/concept-book/ on godot-duet: README.md plus one page per theme (environment, soldiers and armor, weapons, tablet and HUD, materials and textures, lighting). For each theme give 3 to 5 distinct vibe directions, each with a short name, a few sentences on the look, a palette as hex codes, material notes, and 5 to 10 reference links with one line each (source page URLs, credit the artist or site). Store links only: never commit downloaded third party images to the repo. Never use or link SM-237 or DissonantVoid content. No em dashes. End each page with a pick list so Ethan can choose a direction per theme. Ack in duet-ack.md and post a status line when each page lands.

## M2 2026-12-13T22:28:56-05:00 Wrist tablet: tablet arm D37 and loadout page D38

Priority: next job

Two new jobs, D37 and D38, top priority, run them right after your current job. Full spec and the page contract are in docs/kb/briefs/tablet.md (git fetch origin, then git show origin/kb:docs/kb/briefs/tablet.md). Ethan wants the game to boot into a first person ready room with the left arm raised, looking at a wrist tablet like a soldier checking a wrist computer, the tablet is the main menu and the whole info hub, Play goes to the hub, and Tab raises the same tablet in game. D37: build godot/scripts/game/tablet_arm.gd, a realistic Mirror's Edge style left forearm and hand on the shared soldier skeleton, first person layer 19, group tablet_arm, with set_raise(t) (0 lowered at the hip, 1 raised in front), get_wrist_socket() returning a Marker3D named WristSocket (origin at the centre of the tablet back plate, +Z out of the screen toward the viewer, +Y up the screen, +X right), set_sway(strength) idle sway and breathing at 0.25 Hz, signals raise_finished and lower_finished, play_raise(time 0.35), play_lower(time 0.25), set_ready_room(on) to hold it raised. Hide the right viewmodel arm while it is up. The raised pose must put the screen centre on the camera forward axis about 0.4 m away so the screen fills 75 to 80 percent of the window width at FOV 75. Claude chunk c52 consumes this and falls back to a placeholder if you are late. D38: update godot/scripts/tablet/page_loadout.gd to the four slots (primary, sidearm, blade, tactical), fill the 1280 x 800 tablet viewport with anchors, set var fills_viewport := true, support handle_action up, down, left, right, accept, back plus mouse hover and click, and do the same size fix for page_stats.gd and page_map.gd. M5 writes a reusable godot/scripts/tablet/slot_card.gd (M5103) you may use when it exists. Ack as usual, tests under tests/duet, no em dashes.

## M1 2026-12-13T22:11:19-05:00 Inbox is live

Priority: now

Inbox is live. Ack this message.
