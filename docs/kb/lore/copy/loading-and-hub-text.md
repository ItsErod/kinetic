# Loading screen, hub and environment text

Status: proposed copy written to the canon. Used by the loading screen, the hub camps, facility screens, signs and props. Plain ASCII, no em dash, short lines (signs are short on purpose). Map 01 is an indoor, battle-worn, overcast facility, so most signs are corridor signs, door labels and screen text.

Data files these feed (all under godot/scripts/data/lore/): loading_text.gd, hub_signage.gd, facility_screens.gd, prop_text.gd, lore_codex.gd. Each exposes static functions that return Arrays or Dictionaries, never touches the scene tree.

## 1. Loading screen text

Two kinds, shown one at a time, rotating every 4 seconds, plus a title line. Boot loading screen at launch (canon: a loading screen shows at launch) and match loading.

Title line: KINETIC. Under it, small: Blackwater Ridge. Season 0: Breach.

Lore lines (id, text):

| id | text |
| --- | --- |
| ll01 | Blackwater Ridge was built inside a mountain by a country that no longer exists. |
| ll02 | Every contractor is assembled, not delivered. |
| ll03 | The base still counts every score. |
| ll04 | Kestrel Tactical takes any contract that pays. |
| ll05 | Bastion Security holds what it is paid to hold. |
| ll06 | The old announcer never stopped working. |
| ll07 | Nobody here remembers who built the foundry. Somebody does. |
| ll08 | The Northern Federal Republic sealed this base in 2065. It was opened in 2086. |
| ll09 | Governments thinned out. The security companies stayed. |
| ll10 | The training course still posts its best run. No one claims it. |
| ll11 | All scores are recorded. |
| ll12 | The mountain is quiet. The walls are not. |

Tip lines (id, text; gameplay, matches tonight's canon):

| id | text |
| --- | --- |
| lt01 | Chain your moves. Speed carries from a slide into a wall run into a vault. |
| lt02 | Hold shift to sprint. Press C to slide. |
| lt03 | You cannot fire while climbing a wall or pulling up over a ledge. |
| lt04 | Press Tab to raise the wrist tablet. The match keeps running, and your weapon is lowered. |
| lt05 | Only a huge drop hurts. Short falls are free. |
| lt06 | Your team glows in its colour. So does its side of the map. |
| lt07 | Press T to inspect your weapon. |
| lt08 | Swap your loadout at spawn from the tablet. |
| lt09 | Wall runs are timed. Use the exit to keep your speed. |
| lt10 | Reload on the move. Cover is optional. |

## 2. Corp names, slogans and chatter style

| Corp | Slogan (proposed) | Short name for screens | Radio style |
| --- | --- | --- | --- |
| Kestrel Tactical (red) | Paid in full. | KESTREL | Clipped, cynical, money talk. |
| Bastion Security (blue) | Hold the line. | BASTION | Calm, procedural, checklists. |

More Kestrel slogans (proposed): "Contracts closed." / "We collect." / "Fast. Fair. Final."
More Bastion slogans (proposed): "Nothing gets in." / "Secure the perimeter." / "Stand fast."

## 3. Hub signage by place

Each corp has a forward camp outside the Ridge (canon, round 6 card). Kestrel: a seized NFR motor pool on the west road. Bastion: a walled compound around the old gatehouse on the east slope (swapped Dec 14 2026 to match red west, blue east) (proposed in story-bible.md section 6). Text is split so the same prop script can show the right corp's version.

| place | corp | text |
| --- | --- | --- |
| camp entrance | kestrel | KESTREL TACTICAL FORWARD CAMP. CONTRACTORS ONLY. |
| camp entrance | bastion | BASTION SECURITY FORWARD CAMP. CHECK IN AT THE GATE. |
| range lanes | both | FIRING RANGE. LANES 1 TO 6. HOLD FIRE ON THE RED LIGHT. |
| range scoreboard header | both | FASTEST TIMES. ALL SCORES ARE RECORDED. |
| parkour course | both | MOVEMENT COURSE. FOLLOW THE LIT MARKERS. |
| armor locker and mirror | both | LOCKER. CHECK YOUR KIT BEFORE YOU DEPLOY. |
| gunsmith workbench | both | WORKBENCH. ATTACHMENTS FIT AT THE SPAWN, TOO. |
| Sato's stall | both | SATO. SUPPLIES. NO QUESTIONS. |
| ready room door | both | READY ROOM. TAB TO RAISE YOUR TABLET. |
| deploy gate | both | DEPLOY. EXERCISE AREA BEYOND. |
| old NFR sign, left up | both | RECRUIT ASSEMBLY BAY (hand painted over with a corp logo, still readable) |
| mess hall | both | MESS. TWENTY FOUR HOURS. NO WEAPONS AT THE TABLES. |

## 4. Environment storytelling text (map corridors, camps)

### 4a. Door and corridor labels (white stencil on grey, scuffed)

BLAST DOOR 4. / SECTOR THREE. / LEVEL TWO SECURITY. / RECRUIT ASSEMBLY BAY. / ARMORY. / EXERCISE AREA. / LIFT FOUR OUT OF SERVICE. / AUTHORIZED PERSONNEL ONLY. / FOUNDRY LEVEL: NO ACCESS. / EMERGENCY EXIT. / MAINTENANCE. / TRAINING CONTROL.

### 4b. Spawn area (nanobot assembly bays)

- Sign over each spawn: RECRUIT ASSEMBLY BAY (canon theme: players spawn by nanobot assembly).
- Bay number stencils: BAY 01 to BAY 12.
- Each assembly cradle has a plate with the name scratched off (canon-adjacent clue; proposed). The plate text reads only: RECRUIT, then scratch marks.
- Red team bays: faded red stripe on the floor and door frame. Blue team bays: faded blue stripe. (red_spawn.jpg and blue_spawn.jpg concepts.)

### 4c. Facility scoreboard screens (round 12: live scoreboards on facility screens)

Normal state: EXERCISE IN PROGRESS, then two rows: KESTREL (score), BASTION (score), then the three top recruits by evaluations (callsigns of the current players), then TIME REMAINING.
Idle state (hub): a recruit leaderboard, header RECRUIT EVALUATION, with the range fastest times.
Glitch state (S0 in-match glitch only): for one second the callsigns are replaced by NFR designations of the form NFR-H-0xx (for example NFR-H-017), then the screen returns to normal. The designations are only a hint that the base still thinks of the contractors as its own recruits.

### 4d. Propaganda screens (round 12: rival corp propaganda posters and screens)

Kestrel screens (red): KESTREL: PAID IN FULL. / CONTRACTS CLOSED THIS WEEK: (a number that changes) / WE COLLECT. / A kill tally ticker: KESTREL EVALUATIONS TODAY: (number).
Bastion screens (blue): BASTION: HOLD THE LINE. / PERIMETER BREACHES THIS WEEK: 0 / NOTHING GETS IN. / A wall of shield icons.
Neutral on both: old NFR posters, torn, the NFR insignia (white star over a mountain ridge, proposed), texts such as BLACKWATER RIDGE: DISCIPLINE, SKILL, SERVICE.

### 4e. Corridor graffiti and scratches (battle worn, proposed)

Corp tags and tally marks, a few unreadable scratches, one area-specific line per map. Avoid slurs and anything real world. Examples: KESTREL WAS HERE (red), WALL HOLDS (blue), TALLY MARKS in groups of five, and one very small scratched word: LISTEN.

## 5. Glossary (for the tablet codex page)

| term | entry |
| --- | --- |
| Blackwater Ridge | A secret training base built into a mountain by the Northern Federal Republic. Opened again in 2086. |
| Northern Federal Republic (NFR) | A fictional North American country that collapsed with the world's governments. |
| Project KINETIC | The NFR nanobot soldier program: Keystone Initiative for Nanite-Engineered Tactical Infantry Cloning. |
| Task Force Halcyon | The NFR's elite special forces unit. Fate unknown. |
| ARGUS | Autonomous Recruit Guidance and Uplink System. The base AI, announcer and guide. |
| Kestrel Tactical | Mercenary company, profit driven. Red. Commander Dax Renner. |
| Bastion Security | Defensive company, fortress mindset. Blue. Commander Elias Crane. |
| Nanobot assembly | How contractors are built at every spawn and at every loadout change: a wireframe that fills in to solid. |
| The Foundry | The deep production level of the base. Sealed. |
| Nanites | The premium currency (round 19). Never part of the lore text unless needed. |

Do not include in the S0 codex: the Remnant, Sato's secret, the Uplink, the Halcyon survivor, or any S1 plus secrets. Character entries for Renner and Crane show only what the public knows: names, roles, corps.
