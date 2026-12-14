# Rerouted job mv_s11_architecture_doc

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/docs/godot-architecture.md
Write godot/docs/godot-architecture.md describing the current godot/ project layout. First look: Get-ChildItem godot -Recurse -File -Include *.gd,*.gdshader,*.tscn,*.ps1,*.md | Where-Object { $_.FullName -notmatch 'thirdparty' } | Select-Object FullName, and read scripts/main.gd and the first 30 lines of the main scripts. Sections: Overview (Godot 4.8, GDScript, nodes built in code), Boot flow (main.tscn, main.gd PARTS order, autoloads from project.godot), Folder map (one line per folder and per important script), Groups and input actions, Tuning, Tests and gate (tests/smoke.gd, tests/run_tests.gd, tools/gate.ps1), How to add a part, Known gaps. Plain words, no long dashes, under 250 lines.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Do not register input actions; read keys directly with InputEventKey (keycode) in _unhandled_input. Never use the em dash character. Guard everything so it works headless (null checks, no window needed).