# Audio spec (short, started Dec 14 2026)

Owner: KINETIC Art (specs). Source decisions: 00-vision.md section 5 and 05-decisions.md (round 10, Dec 14 2026, 10:18 AM ET).

## Direction

- Pure tactical spatial soundscape. No music for now.
- Priority order: guns first, then movement, then facility ambience, ARGUS and PA, then callouts.
- Realistic, punchy, layered guns with room reverb. Suppressors change the sound. Mechanical reload clicks, bolt rack, brass clinks.
- Movement: footsteps with surface detection (concrete, steel grate), wall run scrape, slide, vault and mantle impacts, ledge hang grab. Normal footstep volume (silent movement is a gadget).
- Facility reverb zones, PA announcements, training drones.

## Sources (Ethan, round 10)

- CC0 libraries only: Freesound (CC0 filter only) and the Sonniss GDC packs. No CC BY, no game rips.
- Raw sound files never go in the repo. They live in the git-ignored godot/assets/thirdparty/ folder, load behind ResourceLoader.exists with a quiet or procedural fallback, and are packed only into builds.
- Every file used is listed in the credits file godot/CREDITS.md (source, pack or Freesound id, author, licence CC0).

## ARGUS voice (Ethan, round 10)

- A local TTS voice, cold and clinical, run on Ethan's machines (no paid voice service, no API keys).
- On screen ARGUS is a waveform. Lines come from lore/copy/argus-lines.md, written in training program language.
- Generated voice files follow the same rule as other audio: git-ignored, packed only into builds.

## Still open

- The full sound list per weapon and move, the mixing and bus layout, reverb zone settings per map, and which local TTS engine and voice to use. Propose them in a question file or a brief before building.

## Hub demo sound (Dec 14 2026, 1:20 PM ET)

Room tones, distant range fire, HVAC, radio chatter and drone hum for the hub demo: see briefs/i08_hub_demo.md section 4 (cue table per space, hub_ambience.gd, the procedural fallback, and the licence checks). The loader looks in res://assets/local/audio/<group>/<id>.ogg first and also in res://assets/thirdparty/audio/ (both folders are git-ignored). Sonniss GDC bundles are royalty free but not CC0: check the licence text before use and keep the raw files out of the repo.
