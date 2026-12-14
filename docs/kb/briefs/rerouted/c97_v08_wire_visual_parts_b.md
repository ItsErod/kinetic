# Job c97_v08_wire_visual_parts_b

Fed to Duet by the KINETIC Duet feeder (Duet must never run dry). Work on branch godot-duet, same gate and rules as your other jobs. Godot only, no Blender.

---

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.
#REVIEW
Second wiring pass, same rules as c94. Pick up everything new under godot/scripts/visual and godot/scripts/hub that c94 did not wire. Also apply MaterialLib materials to anything still using flat albedo colors: range targets, ammo pickups, props in hub_dressing.gd, the elevator and sliding door. Targets get a clear high contrast look (white and orange rings on dark) so they read at distance. Add the team color trim (visual/team_trim.gd) to the spawn pads and zone edges.
Acceptance: gate passes, probe screenshots of the range show readable targets, no untextured flat grey surfaces larger than 2 square meters in any hub shot.
