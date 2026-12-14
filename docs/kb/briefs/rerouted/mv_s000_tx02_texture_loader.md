# Rerouted job mv_s000_tx02_texture_loader

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

Create godot/scripts/game/texture_sets.gd with a static func material_for(set_name: String, team := "neutral") -> StandardMaterial3D that loads <set>_albedo.png, _normal.png, _orm.png (AO red, roughness green, metallic blue, use ORM channel mapping) and _emissive.png if present from res://assets/local/textures/<set>/, falling back to a flat grey material if missing. Also add a PowerShell step to your gate or a short note in docs/kb/06-blender.md stub on kb that creates the junction: cmd /c mklink /J <worktree>\assets\local\textures C:\Users\ethan\kinetic-refs\assets\textures (assets/local/ is git-ignored). No Blender run needed. Headless import and gate only, never the editor window. Acceptance: gate passes, no image files committed.