# Rerouted job mv_s10_lint_docs

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/tools/lint_docs.ps1
The gate already checks godot/ for the forbidden dash, so create a doc linter: godot/tools/lint_docs.ps1, a standalone PowerShell script. It scans every .md file in godot/docs and in the repo root docs folder (the parent folder of godot, then docs) if they exist. For each file it reports: the forbidden long dash (build it with [string][char]0x2014, never type it), lines longer than 400 characters, trailing whitespace, and markdown links to relative files that do not exist. Print one line per problem as path:line: message, then DOCS LINT PASS or DOCS LINT FAIL, and exit 0 or 1 (trailing whitespace and long lines are warnings only). Use $PSScriptRoot to find the folders. Test it with: powershell -NoProfile -ExecutionPolicy Bypass -File godot/tools/lint_docs.ps1 (this one time you may start powershell to run the script).

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Do not register input actions; read keys directly with InputEventKey (keycode) in _unhandled_input. Never use the em dash character. Guard everything so it works headless (null checks, no window needed).