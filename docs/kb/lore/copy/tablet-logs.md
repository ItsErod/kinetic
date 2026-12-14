# Tablet logs, Season 0

Status: proposed copy written to the canon. Three collections for the wrist tablet LOGS page (briefs/tablet.md, page_logs.gd): Kestrel Tactical (red), Bastion Security (blue) and the recovered NFR archive (neutral, white tag). Canon: each corp has its own tablet logs and missions (round 6 card); collectible tablet logs are a story delivery channel (round 1 card).

Rules:

- Season 0 build only. These logs hint but never reveal anything the reveal schedule (story-bible.md section 8) holds for S1 or later. In particular: no log may say Crane trained Halcyon, name Renner on the 2064 roster, say ARGUS is the saboteur, mention the Remnant or the Uplink, or say whether anyone is a copy.
- Later season logs (story-bible.md section 11) stay out of the S0 data files.
- Each entry has an id, a collection, a title, an author, a date (2087-MM-DD for corp logs, the NFR year for archive logs), a body of 3 to 6 short sentences, and an unlock rule (see end). ASCII only, no em dash.
- The data jobs turn this into godot/scripts/data/lore/logs_kestrel.gd, logs_bastion.gd and logs_nfr.gd, each with static entries() -> Array of Dictionaries with keys id, collection, title, author, date, body, unlock.

## Kestrel Tactical (red), collection "kestrel"

**KT-0.01 | Contract terms | Kestrel Contracts Office | 2087-02-03**
Day rate is paid on site, in full, at close of day. Foundry access pays double and is not guaranteed. Any contractor who asks what is in the mountain is welcome to ask the buyer. Paid in full.

**KT-0.02 | Camp set up | Quartermaster | 2087-02-09**
East slope motor pool is ours. Eleven bays, two working lifts, one roof that still holds water out. Red tape marks Kestrel ground. Do not cross the white line the old NFR painted. It was there when we arrived and nobody wants to explain it.

**KT-0.03 | Salvage brief | Commander Renner | 2087-02-14**
Gate is open. Hangar is full of NFR walkers. Strip them. Do not touch the security office on level two. I will handle that one myself. Do not ask.

**KT-0.04 | Walker count | Salvage lead | 2087-02-19**
Fourteen walkers in the hangar, nine with intact actuators. Buyers want the actuators. Nobody has found the cockpit logs and nobody has been told to look.

**KT-0.05 | The voice on the speakers | Contractor, anonymous | 2087-02-27**
The base talks to us like we are cadets. It calls Kestrel a trainee company. The new people laugh at it. Renner does not laugh. He leaves the room when it speaks.

**KT-0.06 | Level two | Salvage lead | 2087-03-04**
The security office door was already unlocked when Renner got there. He told us it was luck. He went straight to the back wall without looking at the floor plan. Strange for a man who says he has never been here.

**KT-0.07 | Sealed ledger | Analyst | 2087-03-11**
Recovered an NFR Defence Ministry payroll ledger for Project KINETIC. Several lines are blacked out by hand, including one instructor stipend. The paper is old but the ink is not. Someone blacked it out after the base was sealed. Flag for Renner.

## Bastion Security (blue), collection "bastion"

**BS-0.01 | Perimeter doctrine | Commander Crane | 2087-02-03**
We hold the gate. We hold the corridors. Nothing leaves this mountain without our say. That includes whatever is still down there. Hold the line.

**BS-0.02 | Camp walls | Engineer | 2087-02-08**
West road gatehouse is now the camp. Three layers of wall, one watch post per corner, one road in. If Kestrel wants to visit it can use the road like everyone else.

**BS-0.03 | Records terminal | Commander Crane | 2087-02-16**
Contractor, you were told to wipe this terminal. You were not told to read it. Wipe it. Do not read it. Return the drive to me and no one else.

**BS-0.04 | Training course | Range officer | 2087-02-21**
The old recruit course still scores itself. Your times show on a screen in the corridor. A ghost line shows the best run in the base. Nobody knows who set it and the date is blank.

**BS-0.05 | Speaker fault | Technician | 2087-03-02**
The base announcer stuttered twice during the last exercise and then went on as if nothing happened. Lights in sector three flickered in time with it. I logged it as a power fault. It was not a power fault.

**BS-0.06 | Night watch | Gate sergeant | 2087-03-10**
Commander Crane watches the contractors run the course after lights out. He does not talk. Last night he stopped one contractor in the corridor and just looked at how they stood. Then he told them to go to bed.

## Recovered NFR archive (neutral, white tag), collection "nfr"

**NFR-ARC 2056-001 | ARGUS commissioning | Defence Ministry | 2056**
ARGUS, the Autonomous Recruit Guidance and Uplink System, is online. It will run recruit drills, scoring and discipline at Blackwater Ridge. Recruits will address it as Argus. It will address them as recruit.

**NFR-ARC 2058-014 | Foundry completion notice | Engineering | 2058**
Deep level foundry complete and sealed to general personnel. Output is classified. Training staff will not ask about it. Doors on the foundry level are controlled by ARGUS only.

**NFR-ARC 2060-007 | Training schedule | Ridge command | 2060**
Instructors are assigned to the training grounds by unit. The special forces course runs six months. Recruits are scored daily and scores are posted in the corridor. Nothing is marked as private.

**NFR-ARC 2062-118 | Batch report | Program office | 2062**
Batch three cleared. Output matches the template in bench tests. ARGUS reports that recruits cannot tell the difference either.

**NFR-ARC 2064-009 | Incident notice | Ridge command | 2064**
An incident occurred on the lower levels on the night of the sixth. Details are classified at the highest level. All personnel on the lower levels are to report to the main gate. Do not discuss the lower levels.

**NFR-ARC 2065-001 | Seal order | Government | 2065**
By order of the government, Blackwater Ridge is sealed. ARGUS will enter standby. ARGUS reply recorded: Acknowledged. Standing by for command. The reply does not say which command.

## Unlock rules (proposed)

- The first log of each collection is given at first boot of that corp (or at first boot for the NFR archive).
- The rest unlock by playing: one per five matches, or one per pickup holo tablet in a map (NFR archive logs are map pickups: small glowing data slates on shelves and desks in the corridors).
- A corp's collection is separate per corp, because corp progress is separate (round 7 card). The NFR archive is shared.
