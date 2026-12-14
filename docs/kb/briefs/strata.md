# Gaming PC (Strata) briefs s13 to s29

Small tests and tools. Each test skips safely (prints SKIP and passes) when the file it tests does not exist yet.

## s13_test_health_component: Unit test: health component

Ethan priority: P5 team deathmatch
Main file: `godot/tests/unit/test_health_component.gd`

Create the new unit test file godot/tests/unit/test_health_component.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test. Read the target script first with Get-Content and only test things that work without a running scene: constants, static functions, pure maths, and scripts that load and .new() without a tree (free Nodes you create with .free()). If the target script does not exist yet (check with FileAccess.file_exists on the res:// path), every test_ method must print "SKIP target missing" and return true. Write 4 to 8 test_ methods.
TARGET: godot/scripts/combat/health_component.gd
WHAT TO TEST: taking damage lowers health, health never goes below zero, death fires once, healing never exceeds max, armor (if the API has it) absorbs damage first. Read the real method and property names first.
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.

## s14_test_match_state: Unit test: match state machine

Ethan priority: P5 team deathmatch
Main file: `godot/tests/unit/test_match_state.gd`

Create the new unit test file godot/tests/unit/test_match_state.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test. Read the target script first with Get-Content and only test things that work without a running scene: constants, static functions, pure maths, and scripts that load and .new() without a tree (free Nodes you create with .free()). If the target script does not exist yet (check with FileAccess.file_exists on the res:// path), every test_ method must print "SKIP target missing" and return true. Write 4 to 8 test_ methods.
TARGET: godot/scripts/match/match_state.gd
WHAT TO TEST: the state names exist, a fresh instance starts in its first state, legal transitions work and an illegal transition is rejected, if there is a reset method it returns to the first state.
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.

## s15_test_weapon_data: Unit test: weapon stats and recoil data

Ethan priority: P4 carbine
Main file: `godot/tests/unit/test_weapon_data.gd`

Create the new unit test file godot/tests/unit/test_weapon_data.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test. Read the target script first with Get-Content and only test things that work without a running scene: constants, static functions, pure maths, and scripts that load and .new() without a tree (free Nodes you create with .free()). If the target script does not exist yet (check with FileAccess.file_exists on the res:// path), every test_ method must print "SKIP target missing" and return true. Write 4 to 8 test_ methods.
TARGET: godot/scripts/data/weapon_stats.gd and godot/scripts/data/recoil_pattern.gd
WHAT TO TEST: default stats are positive (damage, rpm, magazine), the shot interval is sane, the recoil pattern returns a finite Vector2 for shot index 0, 10 and 200 and the first shots mostly kick upward, the pattern is deterministic for the same index.
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.

## s16_test_pool_cooldown: Unit test: object pool and cooldown manager

Ethan priority: P1 support
Main file: `godot/tests/unit/test_pool_cooldown.gd`

Create the new unit test file godot/tests/unit/test_pool_cooldown.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test. Read the target script first with Get-Content and only test things that work without a running scene: constants, static functions, pure maths, and scripts that load and .new() without a tree (free Nodes you create with .free()). If the target script does not exist yet (check with FileAccess.file_exists on the res:// path), every test_ method must print "SKIP target missing" and return true. Write 4 to 8 test_ methods.
TARGET: godot/scripts/systems/object_pool.gd and godot/scripts/systems/cooldown_manager.gd
WHAT TO TEST: the pool hands out and takes back objects without growing past its limit, reused objects are the same instances; the cooldown manager reports ready before use, not ready right after start, and ready again after the time passes (advance it with its update or tick method if it has one).
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.

## s17_test_checkpoints: Unit test: checkpoint tracker and trigger volume

Ethan priority: P2 movement
Main file: `godot/tests/unit/test_checkpoints.gd`

Create the new unit test file godot/tests/unit/test_checkpoints.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test. Read the target script first with Get-Content and only test things that work without a running scene: constants, static functions, pure maths, and scripts that load and .new() without a tree (free Nodes you create with .free()). If the target script does not exist yet (check with FileAccess.file_exists on the res:// path), every test_ method must print "SKIP target missing" and return true. Write 4 to 8 test_ methods.
TARGET: godot/scripts/systems/checkpoint_tracker.gd and godot/scripts/world/trigger_volume.gd
WHAT TO TEST: checkpoints register in order, skipping one does not count, finishing reports a time, resetting clears progress, the trigger volume script loads and .new() works without a tree.
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.

## s18_test_input_setup: Unit test: input actions registered

Ethan priority: P2 movement
Main file: `godot/tests/unit/test_input_setup.gd`

Create the new unit test file godot/tests/unit/test_input_setup.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test. Read the target script first with Get-Content and only test things that work without a running scene: constants, static functions, pure maths, and scripts that load and .new() without a tree (free Nodes you create with .free()). If the target script does not exist yet (check with FileAccess.file_exists on the res:// path), every test_ method must print "SKIP target missing" and return true. Write 4 to 8 test_ methods.
TARGET: godot/scripts/input_setup.gd
WHAT TO TEST: after InputSetup.ensure() every action in this list exists in InputMap: move_forward, move_back, move_left, move_right, jump, crouch, walk, fire, aim, reload, tablet, psx_toggle; calling ensure() twice does not add duplicate events; fire and aim have mouse button events.
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.

## s19_test_input_recorder: Unit test: input recorder

Ethan priority: P11 playtest bot
Main file: `godot/tests/unit/test_input_recorder.gd`

Create the new unit test file godot/tests/unit/test_input_recorder.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test. Read the target script first with Get-Content and only test things that work without a running scene: constants, static functions, pure maths, and scripts that load and .new() without a tree (free Nodes you create with .free()). If the target script does not exist yet (check with FileAccess.file_exists on the res:// path), every test_ method must print "SKIP target missing" and return true. Write 4 to 8 test_ methods.
TARGET: godot/scripts/debug/input_recorder.gd
WHAT TO TEST: the recorder loads and .new() works; is_replaying() is false at the start; start_recording then stop_recording does not crash headless; save_to a path under user://test_recording.json then load_from returns true; load_from a missing path returns false and does not crash.
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.

## s20_gen_build_info: Tool: generate build_info.json

Ethan priority: P8 build info
Main file: `godot/tools/gen_build_info.ps1`

Create godot/tools/gen_build_info.ps1, a standalone PowerShell script used by the auto builder before each export. Parameters: [string]$OutFile = (Join-Path $PSScriptRoot '..\build_info.json'), [string]$Version = '', [int]$MaxChanges = 12. It runs git in the repo root (the parent of the godot folder, found with $PSScriptRoot), and writes UTF-8 JSON with keys: version (the -Version value, else application/config/version read from godot/project.godot with a regex, else 'dev'), sha (git rev-parse --short HEAD), built_at (Get-Date -Format s), changes (an array of up to MaxChanges commit subjects since the last git tag, or the last 12 commits if there is no tag, with the long dash replaced by a plain hyphen; strip a leading 'worker(name): ' prefix and anything in the form (qwen... needs PC gate) at the end), tests (an array of 3 to 6 plain lines: it picks them from changed file paths, for example a change under scripts/player gives 'Run, slide, wall run and mantle in the hub', scripts/weapons gives 'Fire and reload the carbine at the range', scripts/ui gives 'Open the tablet with Tab and the pause menu with Esc', scripts/bots or scripts/ai gives 'Start a team deathmatch against the bots', scripts/audio gives 'Listen to gun and footstep sounds', otherwise 'Walk around the hub and report anything odd'). Print the path written. Never print secrets. Test it with: powershell -NoProfile -ExecutionPolicy Bypass -File godot/tools/gen_build_info.ps1 -OutFile $env:TEMP\build_info_test.json (this one time you may start powershell to run the script) and check it printed a path and the file is valid JSON (ConvertFrom-Json).

## s21_feedback_pusher: Tool: feedback pusher

Ethan priority: P9 feedback
Main file: `godot/tools/feedback_pusher.ps1`

Create godot/tools/feedback_pusher.ps1, a standalone PowerShell script that uploads F9 feedback captures from the game's user data folder. The game writes each capture as a folder %APPDATA%\Godot\app_userdata\KINETIC\feedback\<timestamp>\ containing shot.png and state.json. Parameters: [string]$Folder = (Join-Path $env:APPDATA 'Godot\app_userdata\KINETIC\feedback'), [switch]$DryRun, [int]$Max = 20.
- The endpoint URL comes ONLY from the environment variable KINETIC_FEEDBACK_URL and the optional bearer token from KINETIC_FEEDBACK_TOKEN. Never write a URL or a token into the file. If KINETIC_FEEDBACK_URL is empty print 'FEEDBACK PUSH SKIP no url set' and exit 0.
- For each subfolder that has no uploaded.flag file (oldest first, at most $Max): read state.json, build a multipart form with the fields id (the folder name), version (from state.json if present), state (the JSON text) and the file shot (shot.png), POST it with Invoke-RestMethod (use -Headers @{Authorization = 'Bearer ' + token} only when a token is set, -TimeoutSec 30). On success write uploaded.flag containing the date and print 'pushed <id>'. On failure print 'failed <id>: <short reason>' and continue.
- With -DryRun do not send anything, print what would be sent. Print a final line 'FEEDBACK PUSH DONE sent=N failed=M skipped=K' and exit 0 unless the folder is unreadable.
- Test: create a temp folder under $env:TEMP with one fake capture folder (a 1 pixel png written from a base64 string and a state.json), run the script with -DryRun -Folder that temp folder (this one time you may start powershell to run it), check the output, then delete the temp folder.

## s22_perf_pusher: Tool: frame stats pusher

Ethan priority: P10 frame stats
Main file: `godot/tools/perf_pusher.ps1`

Create godot/tools/perf_pusher.ps1, a standalone PowerShell script that uploads frame time reports. The game writes JSON reports to %APPDATA%\Godot\app_userdata\KINETIC\perf\*.json (one file per session, keys include version, avg_ms, p95_ms, p99_ms, low1_ms, hitches, frames, scene). Parameters: [string]$Folder = (Join-Path $env:APPDATA 'Godot\app_userdata\KINETIC\perf'), [switch]$DryRun, [int]$Max = 30.
- Endpoint only from the environment variable KINETIC_PERF_URL and optional bearer token from KINETIC_PERF_TOKEN. Never write a URL or token into the file. If the URL is empty print 'PERF PUSH SKIP no url set' and exit 0.
- For each *.json that has no matching *.uploaded marker file (oldest first, at most $Max): POST the file content as application/json with Invoke-RestMethod (-TimeoutSec 20, bearer header only when a token is set). On success create <name>.uploaded and print 'pushed <name>'; on failure print 'failed <name>: <short reason>'. Skip files that are not valid JSON (ConvertFrom-Json in try/catch) and print 'bad json <name>'.
- With -DryRun send nothing. Final line: 'PERF PUSH DONE sent=N failed=M skipped=K'.
- Test with a temp folder under $env:TEMP containing one fake report, -DryRun (this one time you may start powershell to run it), then delete the temp folder.

## s23_kb_board_check: Tool: KB job board checker

Ethan priority: P11 docs
Main file: `godot/tools/check_job_board.ps1`

Create godot/tools/check_job_board.ps1, a standalone PowerShell script that reads docs/kb/03-job-board.md (the parent of the godot folder, then docs\kb; if the file does not exist on this branch print 'JOB BOARD SKIP file not on this branch' and exit 0). It parses every markdown table row whose first cell looks like a job id (c##, s##, G###, G###b, M5###, D##). Report: total rows per section heading (the nearest preceding line that starts with ##), counts per status word (queued, in progress, done, merged, failed, skipped, dropped, blocked; match by the status cell starting with the word), duplicate job ids, and rows with an empty status. Print a compact table and a final line 'JOB BOARD OK n jobs' or 'JOB BOARD PROBLEMS k'. Exit 0 unless there are duplicate ids. The long dash must not appear in the output (replace it with a hyphen if found in the input). Test it by running it (this one time you may start powershell): powershell -NoProfile -ExecutionPolicy Bypass -File godot/tools/check_job_board.ps1

## s24_test_range_scoring: Unit test: range scoring helper

Ethan priority: P3 range
Main file: `godot/tests/unit/test_range_scoring.gd`

Create the new unit test file godot/tests/unit/test_range_scoring.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test. Read the target script first with Get-Content and only test things that work without a running scene: constants, static functions, pure maths, and scripts that load and .new() without a tree (free Nodes you create with .free()). If the target script does not exist yet (check with FileAccess.file_exists on the res:// path), every test_ method must print "SKIP target missing" and return true. Write 4 to 8 test_ methods.
TARGET: godot/scripts/systems/range_scoring.gd
WHAT TO TEST: final_time_ms adds one second per missed target and 400 ms per 10 extra shots over par, medal() returns gold, silver, bronze or none at the thresholds, format_ms(41230) is 00:41.230, delta_text gives NEW BEST when the best is 0, save_best only stores a lower time (use a path under user://test_best.cfg and delete it after), and the helper's own self_test() returns true.
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.

## s25_test_frame_stats: Unit test: frame stats

Ethan priority: P10 frame stats
Main file: `godot/tests/unit/test_frame_stats.gd`

Create the new unit test file godot/tests/unit/test_frame_stats.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test. Read the target script first with Get-Content and only test things that work without a running scene: constants, static functions, pure maths, and scripts that load and .new() without a tree (free Nodes you create with .free()). If the target script does not exist yet (check with FileAccess.file_exists on the res:// path), every test_ method must print "SKIP target missing" and return true. Write 4 to 8 test_ methods.
TARGET: godot/scripts/debug/frame_stats.gd
WHAT TO TEST: the script loads and .new() works without a tree; if it has a pure function to add a sample or to compute percentiles, feed it 100 samples of 16.0 ms and 3 of 80.0 ms and check avg, p95 and hitch count are as expected; saving a report writes valid JSON under user://.
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.

## s26_test_feedback_capture: Unit test: feedback capture

Ethan priority: P9 feedback
Main file: `godot/tests/unit/test_feedback_capture.gd`

Create the new unit test file godot/tests/unit/test_feedback_capture.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test. Read the target script first with Get-Content and only test things that work without a running scene: constants, static functions, pure maths, and scripts that load and .new() without a tree (free Nodes you create with .free()). If the target script does not exist yet (check with FileAccess.file_exists on the res:// path), every test_ method must print "SKIP target missing" and return true. Write 4 to 8 test_ methods.
TARGET: godot/scripts/debug/feedback_capture.gd
WHAT TO TEST: the script loads and .new() works without a tree; if it has a function that builds the state dictionary, it contains position, velocity, version and timestamp keys even when no player exists; the folder name helper (if any) has no characters illegal on Windows.
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.

## s27_test_bot_helpers: Unit test: bot helper maths

Ethan priority: P5 team deathmatch
Main file: `godot/tests/unit/test_bot_helpers.gd`

Create the new unit test file godot/tests/unit/test_bot_helpers.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test. Read the target script first with Get-Content and only test things that work without a running scene: constants, static functions, pure maths, and scripts that load and .new() without a tree (free Nodes you create with .free()). If the target script does not exist yet (check with FileAccess.file_exists on the res:// path), every test_ method must print "SKIP target missing" and return true. Write 4 to 8 test_ methods.
TARGET: godot/scripts/systems/bot_aim_model.gd, cover_scoring.gd, bot_parkour_planner.gd and bot_callsigns.gd
WHAT TO TEST: each helper's self_test() returns true; reaction_time(0.0) is greater than reaction_time(1.0); a flat gap of 3 m at sprint speed is jumpable and a 12 m gap is not; classify_move on flat ground returns walk; bot_callsigns.pick_many('red', 20) has 20 unique names.
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.

## s28_test_anim_math: Unit test: animation maths helpers

Ethan priority: P1 animations
Main file: `godot/tests/unit/test_anim_math.gd`

Create the new unit test file godot/tests/unit/test_anim_math.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test. Read the target script first with Get-Content and only test things that work without a running scene: constants, static functions, pure maths, and scripts that load and .new() without a tree (free Nodes you create with .free()). If the target script does not exist yet (check with FileAccess.file_exists on the res:// path), every test_ method must print "SKIP target missing" and return true. Write 4 to 8 test_ methods.
TARGET: godot/scripts/systems/two_bone_ik.gd, spring_damper.gd and locomotion_blend.gd
WHAT TO TEST: each helper's self_test() returns true; a two bone chain with lengths 3 and 4 reaching a target 5 m away is reachable and has the elbow at the right distance from both ends; a spring from 0 toward 1 is within 0.01 after 3 seconds of 1/60 s steps and never goes negative with critical damping; direction_weights for forward motion at 5 m/s has forward weight above 0.9 and weights sum to about 1.
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.

## s29_test_sfx_recipes: Unit test: synth recipes

Ethan priority: P7 sound
Main file: `godot/tests/unit/test_sfx_recipes.gd`

Create the new unit test file godot/tests/unit/test_sfx_recipes.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test. Read the target script first with Get-Content and only test things that work without a running scene: constants, static functions, pure maths, and scripts that load and .new() without a tree (free Nodes you create with .free()). If the target script does not exist yet (check with FileAccess.file_exists on the res:// path), every test_ method must print "SKIP target missing" and return true. Write 4 to 8 test_ methods.
TARGET: godot/scripts/audio/sfx_recipes.gd
WHAT TO TEST: each recipe returns a non empty AudioStreamWAV with 16 bit format and mix_rate above 8000, peak() is above 0.05 and below 1.0, gunshot is longer than click, loopify sets loop_mode to LOOP_FORWARD, the helper's self_test() returns true.
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.
