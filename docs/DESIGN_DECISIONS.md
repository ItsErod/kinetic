# KINETIC design decisions

Ethan's locked choices, newest first. These steer every pass on the game, the art and the Unreal demo. When something here
conflicts with older briefs or concept images, this file wins.

## Bots, progression, VTOL, team size and build order (Dec 15, 2026, batch 4 of 4)

16. **Bots: each has a name and its own personality and play style.** For example a cautious holder, a reckless wall
    runner and a grenade spammer, each with a callsign.
17. **Progression: unlock sights, grips and muzzles by playing.** Unlocks feed the between-round swaps (choice 12).
18. **Escape VTOL: a tilt-rotor, like a near-future Osprey.** Original design, two tilting rotor pods; it lands on the
    helipad for the extraction (choice 8).
19. **Team size: 6 vs 6.**
20. **Build first: the carbine and soldiers in the game.** Order after that: rooftop map, goggle HUD, smart grenade,
    extraction round.

## Respawn, loadout, grenade, destruction and music (Dec 15, 2026, batch 3 of 4)

11. **Death: instant respawn at a team spot.** No respawn timer and no spawn on squadmates; you come back right away
    at your team's spawn point.
12. **Carbine customizing: swap sights, grips and muzzles between rounds.** No full gunsmith. The K7 is built from
    separate sight, grip and muzzle parts so each can be swapped for an alternative.
13. **Smart grenade tracks the last enemy you hit with a shot.** This defines how it steers (choice 3): land a shot
    on an enemy, then throw, and the grenade homes on that enemy.
14. **Destruction: glass and signs break; cover and walls stay solid.** Windows, glass railings and signs shatter
    or fall when shot. Cover, walls and the routes through the map never change.
15. **Soundtrack: heavy electronic, hard drums and bass.**

## Game mode, HUD, factions and sound (Dec 15, 2026, batch 2 of 4)

6. **HUD: projected inside the soldiers' goggles, curved.** The HUD reads as an in-goggle projection: elements sit on a
   gentle curve toward the screen edges (slight barrel bend, edge falloff), not flat boxes stuck to the corners. It ties
   to the goggles in the soldier look (art choice 2).
7. **Main game mode: data extraction.** Grab the data, then escape across the rooftops. The megacity rooftops map
   (choice 2) and wall running (choice 1) are the escape route, so routes from the data site to the exit need
   fast wall run lines and risky shortcuts.
8. **Escape: hold a helipad until a VTOL lands.** The carrying team reaches a rooftop helipad, calls the VTOL and holds
   the pad until it lands and picks them up. The other team wins by stopping the hold.
9. **Factions: two rival private military companies fighting over the same data.** Kestrel Tactical (red armbands and
   helmet bands) and Bastion Security (blue). Both are contractors in the same MultiCam kit; only the team bands tell
   them apart, so the bands must read clearly at range.
10. **Gun sound: big, bassy and cinematic.** Heavy low end, a punchy transient and a long tail off the buildings. Loud
    and dramatic, not dry or realistic.

## Gameplay and world (Dec 15, 2026, batch 1 of 4)

1. **Signature movement: wall running.** Wall running is the move the game is sold on. It gets the most polish (camera
   roll, speed boost, wall kick, chaining), and maps are built around wall run lines.
2. **First map: megacity rooftops.** Season 0 opens on rooftops in a near-future megacity: wall run lines between
   buildings, gaps to jump, ledges to mantle, high and low routes.
3. **Gadget everyone carries: smart grenade.** A grenade that steers toward targets after it is thrown. Standard issue
   for every contractor on both teams.
4. **Time to kill: medium.** In line with most modern shooters: not one burst, not a long sponge. (Working target until
   Ethan sets numbers: the carbine takes about 4 to 6 body hits at close to mid range.)
5. **Rooftop map lighting: golden sunset.** Low, warm sun, long shadows, warm sky, cool shadow fill.

## Art direction (Dec 15, 2026)

1. **K7 carbine finish: black and tan two tone.** Black receiver (upper and lower), tan (flat dark earth) handguard and
   stock. Grip, magazine and small parts stay black.
2. **Soldier heads: modern helmet with goggles and a balaclava,** both teams. No sealed glowing visor.
3. **Team identification: coloured armbands and helmet bands** (Kestrel red, Bastion blue). No glow strips on soldiers
   or weapons.
4. **Uniforms and armor: MultiCam style camo for both teams,** not all black.

These replace the black armored, glowing visor look of the older locked soldier concept (docs/kb/concept on the kb
branch) and the red glow strip on the carbine handguard in the older weapon concept.
