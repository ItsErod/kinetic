# ARGUS voice lines (Season 0)

Status: proposed copy written to the canon voice. Canon (round 3 and 4 cards): ARGUS is the Autonomous Recruit Guidance and Uplink System, the base AI, the in-game announcer and the tutorial guide. Voice is calm, cold, clinical. It is secretly loyal to the original owners and calling them back. On screen it is only an audio waveform (round 22).

Rules for the writer and the code that plays these lines:

- ARGUS never lies outright. It answers the question it was asked and nothing more.
- It treats every contractor as a recruit and every match as an exercise. Both corps are "trainee companies". Kills are "evaluations". Deaths are "casualties" and spawns are "assembly".
- Never name the Remnant, the Uplink, Halcyon or Sato in Season 0 normal lines. Glitch lines may leak one fragment (see GLITCH).
- Short. One or two sentences. No contractions in the clinical lines (it says "do not", not "don't").
- ASCII only, no em dash. Numbers as words in speech where they are short.
- Each line has an id. The data job turns this table into godot/scripts/data/lore/argus_lines.gd (category, id, text, weight, min_gap_s).
- Cooldown: the same category may not repeat inside its min_gap. Never play two lines at once. A glitch line replaces a normal line, never stacks.

Season tag S0 means safe to ship in the Season 0 build. Lines for later seasons are in story-bible.md section 10 and stay out of the S0 data file.

## SPAWN (every assembly, 3 s respawn; keep very short)

| id | text | min_gap_s |
| --- | --- | --- |
| sp01 | Recruit. Assembly complete. | 20 |
| sp02 | Reassembly complete. Continue. | 20 |
| sp03 | Casualty logged. Reassembly in three seconds. Do not resist the process. | 40 |
| sp04 | Assembly complete. Report to the exercise area. | 20 |
| sp05 | Recruit evaluation continues. | 20 |

## MATCH START (team deathmatch)

| id | text | min_gap_s |
| --- | --- | --- |
| ms01 | Exercise begins. Trainee companies Kestrel and Bastion. Evaluation is ongoing. | 0 |
| ms02 | Exercise begins. Ten minutes. All scores are recorded. | 0 |
| ms03 | Trainee companies, take your positions. | 0 |

## MATCH END

| id | text | min_gap_s |
| --- | --- | --- |
| me01 | Exercise concluded. Your scores have been recorded. All scores are recorded. | 0 |
| me02 | Exercise concluded. Trainee company Kestrel leads. | 0 |
| me03 | Exercise concluded. Trainee company Bastion leads. | 0 |
| me04 | Exercise concluded. Scores are equal. Evaluation is inconclusive. | 0 |

## SCORE AND PACE (TDM)

| id | text | min_gap_s |
| --- | --- | --- |
| sc01 | Two minutes remaining. | 0 |
| sc02 | One minute remaining. | 0 |
| sc03 | Trainee company Kestrel is ahead. | 45 |
| sc04 | Trainee company Bastion is ahead. | 45 |
| sc05 | Scores are level. | 45 |
| sc06 | Final ten seconds. | 0 |

## KILL AND DEATH (rare, so they stay meaningful; roughly one in ten events)

| id | text | min_gap_s |
| --- | --- | --- |
| kd01 | Recruit evaluation: satisfactory. Continue. | 60 |
| kd02 | Multiple evaluations in sequence. Noted. | 60 |
| kd03 | Casualty rate exceeds standard. | 90 |
| kd04 | Recruit, you are being observed. | 120 |

## MOVEMENT COMMENTARY (rare, dry, ARGUS grading the recruit)

| id | text | min_gap_s | trigger |
| --- | --- | --- | --- |
| mv01 | Wall run duration exceeds standard. Noted. | 120 | wall run longer than 2 s |
| mv02 | Velocity exceeds the training course record. | 180 | speed above the chain cap at 90 percent |
| mv03 | Slide entry within tolerance. | 120 | slide into cover under fire |
| mv04 | Unauthorized traversal of a restricted surface. Noted. | 150 | wall climb |
| mv05 | Descent exceeds safe limits. Reassembly will be required. | 0 | huge drop death |

## TUTORIAL (movement course, ARGUS as the guide; round 15 and 7)

| id | text | trigger |
| --- | --- | --- |
| tu01 | Recruit. This is the movement course. Follow the lit markers. | course start |
| tu02 | Hold shift to sprint. Speed is the first requirement. | sprint step |
| tu03 | Press C while sprinting to slide. Keep your speed through the slide. | slide step |
| tu04 | Jump toward a wall and hold to run along it. The surface will hold you for a short time. | wall run step |
| tu05 | Vault low obstacles at speed. Do not slow down. | vault step |
| tu06 | Taller ledges require a mantle. Jump toward the ledge and hold. You cannot fire during the climb. | mantle step |
| tu07 | Chain your moves. Speed carried from one move into the next is retained. | chain step |
| tu08 | Wall climb is authorized on marked surfaces. Weapons cannot be used during the climb. | wall climb step |
| tu09 | Movement course complete. Recruit rating: provisional. | course end |
| tu10 | The tablet on your arm holds your records. Press Tab to raise it. | first Tab hint |

## HUB PA (ambient, walkable camp between matches; low volume, from speakers)

| id | text | min_gap_s |
| --- | --- | --- |
| pa01 | Contractors, the firing range is open. | 240 |
| pa02 | Maintenance notice. Lift four is out of service. | 300 |
| pa03 | Recruits are reminded that all exercise scores are recorded. | 300 |
| pa04 | Perimeter status: nominal. | 300 |
| pa05 | Training drones are active in the exercise area. Do not interfere. | 300 |
| pa06 | Reminder. The foundry level is closed to personnel. | 360 |

## GLITCH (Season 0 in-match event, canon from the round 4 card: ARGUS glitches mid-match, flickering lights, garbled lines)

Played only by the glitch event controller, once or twice per match at random, never in the first or last minute. The controller also flickers lights and puts static on facility screens. Normal lines resume afterwards as if nothing happened.

| id | text |
| --- | --- |
| gl01 | Halcyon unit, report to... correction. Recruit, report to the exercise area. |
| gl02 | Command, this facility remains oper... operational. Awaiting... awaiting... |
| gl03 | Exercise in progress. Exercise in prog... Exercise in progress. |
| gl04 | All units. Stand by for... stand by. |
| gl05 | Recruit. You are not... Recruit. Continue. |

Audio direction for garbled lines: tempo wobble, a short stutter on one syllable, a half second of band limited static, the amber waveform flattens to a line then returns. Not a horror voice. The voice stays calm even when the audio breaks.

## SEASON FINALE (Season 0 ending only; not part of normal play)

| id | text |
| --- | --- |
| fi01 | Production schedule resumed. |

Played once at the end of Season 0 when the foundry powers on by itself (canon). Every screen goes amber. Not before the finale event.
