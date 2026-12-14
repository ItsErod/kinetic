# Rerouted job map03_battle_wear

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

Battle-worn facility look (Ethan: "battle-worn with scorch marks and damage"). Add godot/scripts/maps/battle_wear.gd that scatters, deterministically with a seed, decals and props over the facility map: scorch marks (Decal nodes with a procedurally generated soot texture), bullet pock clusters, cracked wall panels, hanging cables, bent railings, fallen ceiling tiles, burnt out light fixtures with flicker, puddles with reflective floor patches, rust streaks. Keep it cheap: at most 150 decals, shared materials, no per decal shadows, MultiMesh for repeated props. Generate textures in code (noise based) so no binary assets are needed. Photographic realism target with the PSX look removed. Commit message starts with map03.
Rules for every job: GDScript for Godot 4.8 under godot/ only, one commit starting with the job id, keep the gate passing (headless script check and import), add a unit test under godot/tests/unit when it makes sense, never open the Godot editor or launch the game on the main desktop (headless commands only), automated runs must use QuietMode (no mouse capture, no focus, no warp). Never use the em dash character anywhere. Read docs/kb/05-decisions.md on the kb branch first for Ethan's decisions (Dec 13 and 14, 2026).
