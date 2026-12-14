> **NO NEON (Ethan, Dec 14 2026, 7:31 AM ET).** Grim hazy overcast daytime, red and blue team light is the only saturated color. See docs/kb/specs/render-photoreal-4k.md.

# Job c96_v07_visual_review_a

Fed to Duet by the KINETIC Duet feeder (Duet must never run dry). Work on branch godot-duet, same gate and rules as your other jobs. Godot only, no Blender.

---

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.
Run the newest dev.N build EXE quietly with --probe --probe-out=<dir>, collect hub_1 to hub_4 and arena shots, and compare them with the diagnosis in docs/kb/briefs/visuals-overhaul.md and the look in 00-vision.md. Write docs/kb/visual-review-1.md: for each shot one line on what is good, what still looks wrong (flat, empty, too dark, too purple, no depth, blurry), and the specific fix. Then append up to 10 new fix jobs: for Claude as new briefs and queue.txt entries, for the small workers as new rows in the V sections of docs/kb/03-job-board.md (the refill script picks them up) with priority 0. Check frame time: FRAMETIME p95_ms must stay at or under 16.7.
Acceptance: docs/kb/visual-review-1.md exists with 4 to 6 shot notes and a fix list, and at least the three worst problems have a queued job.
