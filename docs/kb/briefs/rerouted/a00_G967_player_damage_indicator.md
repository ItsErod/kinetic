# Rerouted job a00_G967_player_damage_indicator

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/scripts/visuals/player_damage_indicator.gd
ESCALATED JOB G967 (failed twice on the M5). Create the file godot/scripts/visuals/player_damage_indicator.gd.
Implement a damage indicator script for the player. Display damage amounts and effects on the screen. Exported vars for display duration and color. Group indicators by damage type. 50 lines. (P4)

Previous error: parse check: Cannot find member "ALIGN_CENTER" in base "TextServer". [line 11: damage_label.text_align = TextServer.ALIGN_CENTER] | Cannot find member "VERTICAL_ALIGN_CENTER" in base "Control". [line 12: damage_label.valign = Control.VERTICAL_ALIGN_CENTER]
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
