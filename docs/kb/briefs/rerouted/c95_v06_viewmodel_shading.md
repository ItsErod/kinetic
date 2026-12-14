# Rerouted job c95_v06_viewmodel_shading

Rerouted from claude because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.
Make the first person view look right. Edit godot/scripts/weapons/gun.gd and ui/hud.gd only where needed, and wire Duet's viewmodel arms (godot/scripts/game/viewmodel_arms.gd or similar, via has_method checks, as in c27).
- Render the viewmodel in its own pass: viewmodel mesh instances on visual layer 18 (add it to the layer table in 05-decisions.md), drawn with a narrower fov (about 55 degrees) so the weapon is not stretched by the wide gameplay fov, and no clipping into walls (a viewmodel depth trick: render_priority plus a small near plane, or a SubViewport overlay if the first is not possible).
- Replace the box built procedural carbine materials with MaterialLib kinds and weapon_material.gd (M5 job) when present: dark gunmetal with edge wear, polymer grip, anodized rail. Add a subtle team color emissive sight dot.
- The muzzle flash gets a short OmniLight3D (energy 6, range 6, 0.05 s) tinted warm, .
- Lighting on the viewmodel must match the scene: it receives ambient from the sky and the sun, and gets a faint rim light in the team color (red or blue) so the arms read at dusk.
Acceptance: probe screenshot with the weapon visible shows readable metal and polymer, correct reflections, no stretched perspective, and no wall clipping when standing at a wall.
