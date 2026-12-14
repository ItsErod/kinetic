# Copy, ARGUS voice lines, tablet logs, loading text

Added Dec 14, 2026 (overnight pass, applies Ethan's card answers). Read first: [../lore/README.md](../lore/README.md), then [../lore/story-bible.md](../lore/story-bible.md) and [../lore/conflicts-and-open-questions.md](../lore/conflicts-and-open-questions.md).

Text jobs apply the canon and the proposed copy in [../lore/copy/](../lore/copy/). The data lives in godot/scripts/data/lore/ so Ethan can change a line in one place. ARGUS is the announcer and tutorial guide (round 3 and 15 cards), voice calm, cold, clinical. The wrist tablet holds the logs and the codex (round 18 and story round 1). The loading screen shows lore and tips (canon: a loading screen shows at launch). There is no music (canon), so ARGUS and the facility are the audio identity.

Voice files are optional and git-ignored (res://assets/local/audio/argus/<id>.ogg). Until voice files exist, lines show as subtitles on the tablet strip. Subtitles are an accessibility feature (round 7).

Ordering for the text lane: data files first (M5401 to M5410), widgets next (G401 to G411), logic next (M5411, M5412), tablet pages (D51 to D54), tests (M5419 to M5421), wiring last (c130, c131 in lore-environment-props.md).

## Jobs in this file

| Job | Worker | Title |
| --- | --- | --- |
| M5401_lore_argus_lines | M5 Pro | ARGUS lines data |
| M5402_lore_logs_kestrel | M5 Pro | Kestrel tablet logs data |
| M5403_lore_logs_bastion | M5 Pro | Bastion tablet logs data |
| M5404_lore_logs_nfr | M5 Pro | NFR archive logs data |
| M5405_lore_loading_text | M5 Pro | Loading screen text data |
| M5406_lore_hub_signage | M5 Pro | Hub signage text data |
| M5407_lore_facility_screens | M5 Pro | Facility screen text data |
| M5409_lore_codex | M5 Pro | Lore codex data (glossary and public character entries) |
| M5411_argus_announcer | M5 Pro | ARGUS announcer: event to line selector |
| M5412_argus_glitch_event | M5 Pro | Season 0 ARGUS glitch event scheduler |
| M5419_test_lore_data | M5 Pro | Unit test: lore data files |
| M5420_test_argus_announcer | M5 Pro | Unit test: ARGUS announcer rules |
| M5421_test_lore_spoiler_guard | M5 Pro | Unit test: Season 0 spoiler guard and em dash guard |
| G401_loading_lore_label | M1 Pro | Loading screen lore label |
| G404_pa_announcement_player | M1 Pro | PA announcement player |
| G405_argus_waveform_widget | M1 Pro | ARGUS audio waveform widget |
| G406_codex_entry_card | M1 Pro | Codex entry card widget |
| G410_glitch_overlay_fx | M1 Pro | Glitch overlay effect |
| G411_log_row_widget | M1 Pro | Tablet log row widget |
| D51_tablet_logs_collections | Claude Duet | Tablet logs page with three collections |
| D52_tablet_codex_page | Claude Duet | Tablet codex page |
| D54_tablet_argus_strip | Claude Duet | ARGUS waveform strip on the tablet header |

### M5401_lore_argus_lines: ARGUS lines data

Ethan priority: P7 sound (lore)
Main file: `godot/scripts/data/lore/argus_lines.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure data script: extends RefCounted, no class_name, all static, no scene access, plain ASCII. Copy the text from the named copy doc exactly (fix nothing, add nothing). Source: docs/kb/lore/copy/argus-lines.md, every table except SEASON FINALE. Provide: static func all_lines() -> Array of Dictionaries with keys id, category (spawn, match_start, match_end, score, kill_death, movement, tutorial, hub_pa, glitch), text, min_gap_s (0 when the table has none), trigger (String, empty when none). static func by_category(cat: String) -> Array, static func get_line(id: String) -> Dictionary (empty when missing), static func finale_line() -> Dictionary with the fi01 line. Keep SEASON FINALE out of all_lines().

Acceptance: Smoke test passes, all ids from the doc are present (count printed).

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5402_lore_logs_kestrel: Kestrel tablet logs data

Ethan priority: P8 tablet (lore)
Main file: `godot/scripts/data/lore/logs_kestrel.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure data script: extends RefCounted, no class_name, all static, no scene access, plain ASCII. Copy the text from the named copy doc exactly (fix nothing, add nothing). Source: docs/kb/lore/copy/tablet-logs.md, section Kestrel Tactical. static func entries() -> Array of Dictionaries with keys id, collection ("kestrel"), title, author, date, body, unlock (the first entry has unlock "first_boot", the rest "match_5n" where n counts up: match_5, match_10 and so on). Also static func get_entry(id: String) -> Dictionary and static func count() -> int.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5403_lore_logs_bastion: Bastion tablet logs data

Ethan priority: P8 tablet (lore)
Main file: `godot/scripts/data/lore/logs_bastion.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure data script: extends RefCounted, no class_name, all static, no scene access, plain ASCII. Copy the text from the named copy doc exactly (fix nothing, add nothing). Source: docs/kb/lore/copy/tablet-logs.md, section Bastion Security. Same shape and functions as logs_kestrel.gd (collection "bastion").

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5404_lore_logs_nfr: NFR archive logs data

Ethan priority: P8 tablet (lore)
Main file: `godot/scripts/data/lore/logs_nfr.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure data script: extends RefCounted, no class_name, all static, no scene access, plain ASCII. Copy the text from the named copy doc exactly (fix nothing, add nothing). Source: docs/kb/lore/copy/tablet-logs.md, section Recovered NFR archive. Same shape as logs_kestrel.gd (collection "nfr"), but every unlock is "pickup" (map data slate) except the first, which is "first_boot".

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5405_lore_loading_text: Loading screen text data

Ethan priority: P8 build info (lore)
Main file: `godot/scripts/data/lore/loading_text.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure data script: extends RefCounted, no class_name, all static, no scene access, plain ASCII. Copy the text from the named copy doc exactly (fix nothing, add nothing). Source: docs/kb/lore/copy/loading-and-hub-text.md section 1. static func lore_lines() -> Array of Dictionaries {id, text}, static func tip_lines() -> Array, static func title_line() -> String ("KINETIC"), static func subtitle() -> String ("Blackwater Ridge. Season 0: Breach."), static func pick(rng_seed: int, count: int) -> Array returning count lines alternating lore and tip, deterministic for the seed.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5406_lore_hub_signage: Hub signage text data

Ethan priority: P6 look (lore)
Main file: `godot/scripts/data/lore/hub_signage.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure data script: extends RefCounted, no class_name, all static, no scene access, plain ASCII. Copy the text from the named copy doc exactly (fix nothing, add nothing). Source: docs/kb/lore/copy/loading-and-hub-text.md section 3 (table of place, corp, text) and section 4a (door labels). static func for_place(place: String, corp: String) -> String (returns the corp specific text, else the "both" text, else empty), static func places() -> Array of place ids (lowercase, underscores), static func door_labels() -> Array of Strings.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5407_lore_facility_screens: Facility screen text data

Ethan priority: P6 look (lore)
Main file: `godot/scripts/data/lore/facility_screens.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure data script: extends RefCounted, no class_name, all static, no scene access, plain ASCII. Copy the text from the named copy doc exactly (fix nothing, add nothing). Source: docs/kb/lore/copy/loading-and-hub-text.md sections 2 and 4d plus the scoreboard states in 4c. static func slogans(corp: String) -> Array (kestrel, bastion, nfr), static func scoreboard_headers() -> Dictionary with keys normal, idle, glitch, static func glitch_designation(index: int) -> String returning NFR-H-0xx with xx = 10 + index % 80 formatted to two digits, static func propaganda_lines(corp: String) -> Array.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5409_lore_codex: Lore codex data (glossary and public character entries)

Ethan priority: P8 tablet (lore)
Main file: `godot/scripts/data/lore/lore_codex.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure data script: extends RefCounted, no class_name, all static, no scene access, plain ASCII. Copy the text from the named copy doc exactly (fix nothing, add nothing). Source: docs/kb/lore/copy/loading-and-hub-text.md section 5 (glossary) plus public entries for Dax Renner and Elias Crane that state only their name, role and corp (use the Season 0 safe wording: Renner, commander of Kestrel Tactical, a former NFR soldier; Crane, commander of Bastion Security). static func entries() -> Array of Dictionaries {id, category (place, faction, term, person), title, body}, static func get_entry(id: String) -> Dictionary. Do NOT add the Remnant, Sato's secret, the Uplink or any S1 plus secret.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5411_argus_announcer: ARGUS announcer: event to line selector

Ethan priority: P7 sound (lore)
Main file: `godot/scripts/systems/argus_announcer.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5401

Class extends RefCounted (no scene access) that picks the next ARGUS line for a game event. Events: spawn, match_start, match_end(winner), score_update(kestrel, bastion, seconds_left), kill, death, movement(kind), tutorial(step_id), hub_pa. func pick(event: String, args: Dictionary, now_s: float) -> Dictionary returns {id, text} or an empty Dictionary. Rules: category min_gap_s from argus_lines.gd (preload guarded by ResourceLoader.exists, empty dictionary when missing), never repeat the last two lines of a category, never return two lines closer than 1.5 s, kill and death events fire only about one time in ten (deterministic with a seed var). Mute flag. Glitch lines are never returned from pick().

Acceptance: Unit test by you passes (cooldowns, no repeat, no glitch).

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5412_argus_glitch_event: Season 0 ARGUS glitch event scheduler

Ethan priority: P5 team deathmatch (lore)
Main file: `godot/scripts/systems/argus_glitch_event.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5401

Class extends Node that, while a match runs, schedules the Season 0 ARGUS glitch (canon: flickering lights, garbled lines) once or twice per match at random times, never in the first or last 60 seconds. Signals glitch_started(kind, line_id), glitch_ended. Kinds: lights, screens, line, all. On start it emits the signal and, for line and all, picks a glitch line from argus_lines.gd; for lights it calls the group neon_flicker (neon_flicker_manager) if it exists. Duration 0.6 to 2.5 s. enabled var (default true). Deterministic with a seed var for tests. No audio code here, only signals.

Acceptance: Unit test: with seed 7 and a 600 s match, 1 or 2 glitches, none in the first or last 60 s.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5419_test_lore_data: Unit test: lore data files

Ethan priority: P11 docs (lore)
Main file: `godot/tests/unit/test_lore_data.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5401 to M5410

Unit test file read by tests/run_tests.gd: extends RefCounted, every method named test_* takes no arguments and returns a bool. If the target script does not exist (FileAccess.file_exists on the res:// path), print SKIP target missing and return true. 4 to 8 test methods. Target: godot/scripts/data/lore/*.gd. Checks: every data file loads, ids are unique inside each file, every log body has 3 to 6 sentences (count periods), every text is plain ASCII, every id mentioned in the argus table exists. Print the file name of any failure.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5420_test_argus_announcer: Unit test: ARGUS announcer rules

Ethan priority: P11 docs (lore)
Main file: `godot/tests/unit/test_argus_announcer.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5411

Unit test file read by tests/run_tests.gd: extends RefCounted, every method named test_* takes no arguments and returns a bool. If the target script does not exist (FileAccess.file_exists on the res:// path), print SKIP target missing and return true. 4 to 8 test methods. Target: godot/scripts/systems/argus_announcer.gd and argus_glitch_event.gd. Checks: cooldown respected, no repeat of the last two lines in a category, no glitch lines from pick(), mute works, two lines never closer than 1.5 s, the glitch scheduler never fires in the first or last 60 s and fires 1 or 2 times in 600 s with a fixed seed.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5421_test_lore_spoiler_guard: Unit test: Season 0 spoiler guard and em dash guard

Ethan priority: P11 docs (lore)
Main file: `godot/tests/unit/test_lore_spoiler_guard.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5401 to M5409

Unit test file read by tests/run_tests.gd: extends RefCounted, every method named test_* takes no arguments and returns a bool. If the target script does not exist (FileAccess.file_exists on the res:// path), print SKIP target missing and return true. 4 to 8 test methods. Target: all text in godot/scripts/data/lore/*.gd. Checks: no em dash character (U+2014) and no en dash (U+2013) anywhere; the words Remnant, Uplink, Sato and Halcyon do not appear in normal ARGUS categories (only the glitch category may contain Halcyon); the words Remnant and Uplink do not appear in any log, loading line, signage, screen or codex text; the phrase 'trained Task Force Halcyon' does not appear anywhere. Print the offending id on failure.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### G401_loading_lore_label: Loading screen lore label

Ethan priority: P8 build info (lore)
Main file: `godot/scripts/ui/loading_lore_label.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5405

Small self-contained node or UI script, one file, guarded against missing resources, safe headless. A Label that cycles lines from godot/scripts/data/lore/loading_text.gd (pick(seed, 12)) every 4 seconds with a 0.4 s fade, showing nothing when the data file is missing. Props: interval, seed. Extends the idea of job G024 (loading screen tips) but is its own file. Bottom centre, small readable text, soft white.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### G404_pa_announcement_player: PA announcement player

Ethan priority: P7 sound (lore)
Main file: `godot/scripts/audio/pa_player.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5401, M5411

Small self-contained node or UI script, one file, guarded against missing resources, safe headless. A Node that plays the hub PA at low volume: every 240 to 360 s picks a hub_pa line from argus_announcer (or argus_lines directly when the announcer is missing), emits line_started(id, text), and plays an AudioStreamPlayer3D if a stream for the id exists at res://assets/local/audio/argus/<id>.ogg (voice files are git-ignored and optional). With no audio file it only emits the signal and shows a subtitle through a signal for the HUD. Mute flag.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### G405_argus_waveform_widget: ARGUS audio waveform widget

Ethan priority: P8 tablet (lore)
Main file: `godot/scripts/ui/argus_waveform.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Small self-contained node or UI script, one file, guarded against missing resources, safe headless. Round 22 canon: ARGUS on screen is an audio waveform. A Control that draws a thin horizontal waveform (about 64 points) in a cool white line (not red or blue). States: idle (a nearly flat line with a slow tiny ripple), speaking (a lively waveform driven by a fake level from an envelope array or from set_level(x)), glitch (the line breaks into jagged steps for 0.3 s then flattens). Methods set_state(name), set_level(x: float), size follows the Control. Amber reserved for the finale (no amber).

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### G406_codex_entry_card: Codex entry card widget

Ethan priority: P8 tablet (lore)
Main file: `godot/scripts/tablet/codex_entry_card.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Small self-contained node or UI script, one file, guarded against missing resources, safe headless. A Control card for the tablet codex page at 1280 by 800 viewport scale: title (Label, 28 px), category tag (small, 18 px), body (RichTextLabel, 22 px, autowrap). func setup(entry: Dictionary) taking {id, category, title, body}. Focus style for keyboard and gamepad. Follows the tablet theme helper (tablet_theme.gd) when it exists.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### G410_glitch_overlay_fx: Glitch overlay effect

Ethan priority: P5 team deathmatch (lore)
Main file: `godot/scripts/fx/glitch_overlay.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Small self-contained node or UI script, one file, guarded against missing resources, safe headless. A CanvasLayer with a ColorRect and a small canvas_item shader (scanline offsets, 2 percent horizontal tear, brief noise) that plays for the duration of an ARGUS glitch: func play(duration := 1.0, strength := 0.5), auto hides after. Very subtle on the player screen (it must never obscure aiming), stronger on facility screens (pass a strength). Never uses red or blue tinting. Respects a motion reduction flag in settings_store when it exists.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### G411_log_row_widget: Tablet log row widget

Ethan priority: P8 tablet (lore)
Main file: `godot/scripts/tablet/log_row.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Small self-contained node or UI script, one file, guarded against missing resources, safe headless. A Control row for the tablet LOGS list: setup(entry: Dictionary, locked: bool) showing id, title, author and date in one line (locked shows the id and a lock text "LOCKED" without the title), a small collection colour bar on the left (red for kestrel, blue for bastion, white for nfr, taken from corp_data.colour_of when it exists). 1280 by 800 tablet scale, text sizes 18 to 26.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### D51_tablet_logs_collections: Tablet logs page with three collections

Ethan priority: P8 tablet (lore)
Main file: `godot/scripts/tablet/page_logs.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5108 page_logs merged, M5402 to M5404, G411

Godot only, new files only unless stated, no PC shell, tests under tests/duet/. Edit page_logs.gd (you may, after M5108 is merged) to show three tabs: KESTREL, BASTION, ARCHIVE, each a list of log rows (G411 when it exists) from logs_kestrel.gd, logs_bastion.gd, logs_nfr.gd, opening a log shows title, author, date and body. Locked entries show LOCKED. The tablet page contract applies (1280 by 800, handle_action, page_title). Corp tab order follows the player's active corp.

Acceptance: Existing tests updated and passing, page contract test passes, gate passes.

RULES FOR THIS JOB: Godot only, no PC shell. Follow the tablet page contract and the ownership table in 02-architecture.md. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Lore text comes only from docs/kb/lore/.

### D52_tablet_codex_page: Tablet codex page

Ethan priority: P8 tablet (lore)
Main file: `godot/scripts/tablet/page_codex.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5409, G406

Godot only, new files only unless stated, no PC shell, tests under tests/duet/. New tablet page page_codex.gd following the tablet page contract: a list on the left by category (place, faction, term, person), the selected entry on the right (G406 card when it exists). Data from lore_codex.gd. Register it in the registry only through the tablet_ui append rule or ask in questions/.

RULES FOR THIS JOB: Godot only, no PC shell. Follow the tablet page contract and the ownership table in 02-architecture.md. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Lore text comes only from docs/kb/lore/.

### D54_tablet_argus_strip: ARGUS waveform strip on the tablet header

Ethan priority: P8 tablet (lore)
Main file: `godot/scripts/tablet/argus_strip.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: G405

Godot only, new files only unless stated, no PC shell, tests under tests/duet/. A thin strip Control for the tablet header that hosts the G405 waveform and a short status text ("ARGUS: STANDING BY" or "ARGUS: ONLINE"), reacts to the line_started signal of the PA player or the announcer to switch to speaking for the line length. Falls back to a flat line when G405 is missing.

RULES FOR THIS JOB: Godot only, no PC shell. Follow the tablet page contract and the ownership table in 02-architecture.md. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Lore text comes only from docs/kb/lore/.


