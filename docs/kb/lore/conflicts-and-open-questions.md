# Conflicts resolved and open questions

Rule used (Ethan's instruction for this pass): where tonight's answers (Dec 14, rounds 5 and 6) conflict with older ones, tonight's newer answers win. Each conflict below says what older answer is replaced, what the workers should build, and what is still unclear for Ethan.

## Conflicts resolved

| # | Older answer | Tonight's newer answer (wins) | What workers build now | Still unclear |
|---|---|---|---|---|
| C1 | Round 10 and the vision doc: top speed grounded, Mirror's Edge speed, "not Titanfall or Ghostrunner blistering". | Round 5: base running faster, closer to Titanfall. | Titanfall pace targets in [../briefs/lore-movement-gunplay.md](../briefs/lore-movement-gunplay.md). The old "Mirror's Edge pace" lines in 00-vision.md and P2 in the job board are superseded for speed. The realistic Mirror's Edge look (clean forms) stays as the visual style. | Exact numbers: workers tune, Ethan playtests. |
| C2 | Round 10: "Momentum rewards: none", bhop and slide hop allowed with a capped speed gain. | Round 5: momentum carries, chaining moves builds speed. | A momentum chain system: speed carries between slide, wall run, vault and jump, and rises as moves are chained, up to a raised cap. | Is there still any cap on pure bhop speed? Default: soft cap that rises with chaining. |
| C3 | Vision and 9:55 PM list: wall run, slide hop, mantle, vault first, then wall kick, ledge hang, grapple, ziplines. | Round 5: v0.2.0 moves that matter are wall run, slide, vault and mantle, wall climb. | Wall climb is added. Grapple and double jump stay only as gadgets in the pool (round 8 and round 10), not core v0.2.0 moves. Ledge hang and ziplines stay on the later list. | Is ledge hang still wanted for v0.2.0? Default: later. |
| C4 | Round 22: falling off the Rooftop Yard roof gives a short grapple save window, then death. | Round 5: v0.2.0 parkour list has no grapple. | No grapple save window in v0.2.0. Falling off the roof edge is plain death (kill volume below the roof). Keep the old rule as a note in the Rooftop Yard brief for when the grapple gadget ships. | Does the grapple gadget return the save window later? |
| C5 | Round 12 and round 22: first map to build is the outdoor Rooftop Yard, medium, rainy dusk default, neon megacity skyline. | Round 6: first map for v0.2.0 is large, overcast daytime, mostly indoor facility corridors, built for 6v6, battle-worn. | Map 01 is the large indoor overcast facility map. The Rooftop Yard stays canon and keeps its round 22 features (medium, 6v6, three lanes, crane, neon megacity skyline) but moves behind map 01. Rainy dusk and neon stay as a lighting variant (round 12: each map gets lighting and weather variants). | Is the Rooftop Yard still map 02, or cut for v0.2.0? Which story location is map 01 (Kill House scaled up, a barracks wing, other)? Does the neon megacity skyline still fit now that the first map is overcast and indoors? |
| C6 | Round 12 and the realism pass: rainy neon dusk is the default mood. | Round 6: overcast daytime first map. | World look: grim hazy overcast day for every map (flat soft light, grey sky, thick grey or amber fog, bloom on practical lamps, wet concrete). The rainy neon dusk variant is deleted (Ethan, Dec 14, 7:31 AM ET: drop the neon). | None. |
| C7 | PSX and low poly look (earlier pick). | Removed at 10:20 PM Dec 13 (already in 05-decisions.md). | Nothing PSX anywhere, including props, signs and decals. | None. |
| C8 | Round 9 HUD minimal; then Fallout 4 and Iron Man visor HUD (2:51 PM); then HUD 1 plus HUD 4 (10:55 PM). | Round 6: minimal HUD, mostly diegetic on the wrist and weapon. | Consistent with the 10:55 PM pick. Visor HUD (c57) stays superseded. Keep only the thin angular panels for speed, wallrun meter and compass. | Confirm the three angular panels still count as "minimal". |
| C9 | Round 20 and the vision doc: RTX 5080 at ultra uncapped, as high as possible. | Round 6: target 240 fps on the 5080. | Perf budget target 240 fps (about 4.2 ms frame) on the 5080 at the default high preset; the minimum spec 90 fps on low (round 20) is unchanged. | None. |
| C10 | Round 13: light random recoil; round 5 of cards: medium TTK like Titanfall or Apex. | Round 5 tonight restates both: light arcade recoil, medium Titanfall TTK. | Same direction, now with numbers in the tuning targets. | None. |
| C11 | Round 9: fall damage only on extreme heights. | Round 5 tonight: fall damage only on huge drops. | Same rule, now with a threshold. | The exact height. Default in the brief. |
| C12 | Story v1 timeline used 2084 as the Season 0 year; the vision doc says year 2087. | Round 23: story year 2087. | Season 0 is 2087. Older timeline years stay (proposed); about 22 years since the 2065 seal. | None. |
| C13 | Story v1 asked who the Arms Dealer is and left name, look and age open. | Rounds 22 and 23: Sato, heavily cybernetic, half rebuilt. | Sato is the canon name everywhere. | First name, age, which half is rebuilt. |
| C14 | Story v1 left the Halcyon Incident cause open, left the Remnant goal open, left the Season 3 alliance open. | Round 23: government sealed the base to hide the cloning program; the Remnant want to wipe out the corps; Kestrel and Bastion team up uneasily on some missions only. | Written into the bible as canon. | Details of what happened inside; how far the alliance goes. |
| C15 | Round 1 and round 2: story is "light lore through signage and environment only". | Story rounds 1 to 8 and 22 and 23: full story, delivered by environment, trailers, ARGUS, tablet logs and in-match events. | Lore is now used across the game: maps, characters, tablet copy, ARGUS lines, loading text. Systems that need real story (corp choice with separate progress, solo story maps) are listed in the bible but are not v0.2.0 scope unless Ethan says so. | Which story features ship with v0.2.0. |

## Open questions to ask Ethan in the morning (cards, as he likes)

1. Map order: is the new large indoor overcast facility map the first PvP map, with the Rooftop Yard as map 02 or later? What is map 01 in the story (a scaled up Kill House, a barracks wing, something else) and what is it called?
2. Rooftop Yard skyline: neon megacity (round 22) or the dead NFR garrison town (story v1)? Ethan dropped all neon on Dec 14, so the skyline is a grey hazy city or the dead NFR garrison town, never a neon megacity.
3. Movement: any cap left on bhop and slide hop speed now that chaining builds speed? Is ledge hang still wanted in v0.2.0 next to wall climb? May the player shoot while vaulting (default in the brief: yes)?
4. Sato: first name, age, which half of the body is rebuilt, voice style.
5. Remnant leader: a name and rank we can say aloud, and is the leader a human survivor or a Halcyon copy? (They stay faceless either way.)
6. What happened inside the Ridge in the 2064 Halcyon Incident, and what exactly Renner saw and where his scars came from.
7. Which season's logs expose Crane's Halcyon past, and does he ever say it in the open (v1 proposes S1 logs, S3 admission).
8. Season 3 alliance: which missions, and do the corps ever share a camp or radio channel?
9. NFR insignia and flag: is a white five point star over a mountain ridge right?
10. Season 0 launch map list (3 or 4) and whether the Tower ships at launch.
11. Season weapons, gadgets, modes and the names of mid-season events (all proposals today).
12. First trailer tagline (v1 options: "Built to fight. Never told why.", "Every recruit is assembled.", "The base remembers.").
13. Names of the old NFR sites ARGUS spreads to after Season 3.
14. HUD: confirm the thin angular speed, wallrun and compass panels stay under "minimal HUD".
15. Missing record: "Round 22, card 3 of 3" has no recorded answers in the KB or the bot's notes. Ask again or paste it.
16. Which story features ship in v0.2.0: corp choice at first boot, separate progress per corp, tablet logs only, or logs plus solo story maps?
