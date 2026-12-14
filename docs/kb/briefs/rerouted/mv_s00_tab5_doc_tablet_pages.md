# Rerouted job mv_s00_tab5_doc_tablet_pages

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/docs/tablet-pages.md
Create godot/docs/tablet-pages.md, a short guide (under 120 lines) for anyone adding a page to the wrist tablet. Read docs/kb/briefs/tablet.md first (the section TABLET PAGE CONTRACT and the page ids) and godot/scripts/tablet/page_loadout.gd as a working example. Cover: the 1280 x 800 viewport, the required and optional members of a page, the signals, palette and font sizes, how to register a page id in tablet_ui.gd (read it first and describe only what exists), how input reaches a page (mouse raycast, keyboard, gamepad), and a minimal 30 line example page. Plain ASCII, never use the em dash character.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Do not register input actions. Never use the em dash character. Guard everything so it works headless (null checks, no window needed). Do not open the Godot editor. Headless test runs only.