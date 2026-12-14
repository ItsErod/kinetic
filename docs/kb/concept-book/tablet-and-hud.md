# Tablet and HUD

This page sets the look for the two screens a KINETIC operator carries: the rugged wrist computer on the left forearm, which is the main menu and info hub, and the visor HUD that floats inside the helmet in power armor style with player chosen colours. It pulls from real wrist devices and game props, film screen graphics, diegetic game interfaces and military typography, so the menu, the HUD and the facility signage feel like one designed system.

## A. Field Issue Wrist Unit

The wrist computer as a physical object first: a chunky, chamfered polymer and steel housing strapped to the forearm, recessed screen behind thick glass, guarded buttons, a rotary knob and a cable run to the chest rig. The screen is low resolution on purpose, with a monochrome or two tone display that the menu UI can live on. It should read as issued kit that survived years of training runs, not a consumer smartwatch.

Palette: #2b2e33 gunmetal housing, #4a4f55 rubber strap, #8a8f94 brushed bezel, #e8e4da off white stencil, #ffb02e amber screen, #36e0ff cyan screen

Materials:
- Glass filled polymer shell with soft chamfers that catch a rim highlight, scuffed on the outer edge where it hits walls.
- Rubberised strap and button guards, matte and slightly dusty.
- Thick screen glass with a faint scratch layer and fingerprint smudge over an emissive display.
- Stencilled unit number and team chevron on the housing in white paint, chipped at the corners.

References:
- [Wrist Device Model](https://james113.artstation.com/projects/Aql18V): a detachable wrist PDA with scanner and fold out projectors, raised into view to read stats, very close to our menu idea, credit: James Miranda (ArtStation)
- [Pip-Boy 3000 Mk IV](https://ibergman.artstation.com/projects/Dl6DO): clean hard surface model of the best known game wrist computer, good for knob, faceplate and arm padding proportions, credit: Isaac Bergmann (ArtStation)
- [Sci-Fi Military Communicator Game-Ready Asset](https://mariksmorgan.artstation.com/projects/eRGZVG): weathered tactical device with a monochrome pixel grid screen, a strong match for the low res display, credit: Mariks Morgan (ArtStation)
- [Gameready Casio G-Shock](https://polycount.com/discussion/228514/gameready-casio-g-shock): a real rugged watch built as a first person hand prop, useful for scale and triangle budget on the forearm, credit: Polycount forum thread
- [Design Notes: mobiGlas](https://robertsspaceindustries.com/comm-link/engineering/14466-Design-Notes-MobiGlas): how a game designed its wrist worn AR device, hardware and holographic apps together, credit: Roberts Space Industries (Star Citizen)
- [Making everything new, old again in Alien: Isolation](https://www.engadget.com/2014-03-19-making-everything-new-old-again-in-alien-isolation.html): why chunky lo-fi hardware and dated screens feel believable and tactile, credit: Engadget

## B. Power Armor Visor

The HUD as a layered display projected on the inside of the visor, in the spirit of the Iron Man helmet: curved data arcs that follow the face shape, a centre reticle, readouts parked at the edges and a slight parallax as the head turns. Everything is built from thin lines and one accent colour that the player can change, defaulting to team red or team blue. Keep the centre of the screen clear for parkour and gunplay.

Palette: #0b0e12 visor black, #ff2a3a team red, #2a7bff team blue, #36e0ff cyan default, #ffb02e amber warning, #f2f4f5 white text

Materials:
- Emissive line work with a soft bloom, drawn as if on curved glass, with a faint chromatic fringe at the edges.
- A thin smoked visor tint and rain droplet layer between the eye and the world.
- Colour driven by a single hue parameter so player choice and team colour swap cleanly.

References:
- [Heads up: the oral history of Iron Man's original HUD](https://beforesandafters.com/2019/03/18/heads-up-the-oral-history-of-iron-mans-original-hud): the team behind the first film HUD explains the design process for the helmet view, credit: Ian Failes, befores & afters
- [Design of The Avengers: Interface designs and HUDs](https://www.hudsandguis.com/2013/05/15/the-avengers/): breakdown of the Iron Man HUD and Stark interfaces, a key reference for curved visor layouts, credit: Cantina Creative and Jayse Hansen, via HUDS+GUIS
- [The craft of screen graphics and movie user interfaces](https://www.pushing-pixels.org/?p=7447): interview on how the stereo Avengers HUD was researched and built, credit: Jayse Hansen interviewed by Pushing Pixels
- [Titanfall 2 HUD Remix](https://comhaltacht.artstation.com/projects/W34VN): a lore friendly pilot visor HUD redesign with element breakdowns, very close to our genre, credit: comhaltacht (ArtStation)
- [Far Isle UI / UX](https://comhaltacht.artstation.com/projects/vJ2RoO): ODST helmet and goggle HUDs that blend grounded Arma style with clean military sci-fi, credit: Kieran Baker (ArtStation)
- [Call of Duty: Infinite Warfare UI](https://hudsandguis.com/home/2016/11/29/cod-infinity-warfare-ui): HUD vectors shown before and after colour and effects, a good lesson in restraint, credit: Ash Thorp, via HUDS+GUIS

## C. Diegetic World Screens

Interfaces that exist inside the world, not on top of it: health on the suit spine, ammo on the weapon, a route ping on a wall, terminal screens in the facility. This direction keeps the flat HUD minimal and pushes information onto the body, the wrist and the environment, like Dead Space and the Mirror's Edge runner vision. Screens in the arena are dim, slightly analog and tinted by the rain and haze around them.

Palette: #1a1d21 dark bezel, #3b4046 wet steel, #36e0ff cyan holo, #ffb02e sodium amber, #ff2a3a team red, #2a7bff team blue, #d9d6cc paper white

Materials:
- Emissive panels with scanline and pixel grid detail, slightly crushed blacks, glow bleeding into fog.
- Holographic projections as thin cyan planes with edge falloff and flicker, always tied to a physical emitter.
- Wall terminals in painted steel housings with scratched acrylic covers.

References:
- [Dead Space 2: Diegetic Interface Design](https://www.hudsandguis.com/2012/08/22/dead-space-2-diegetic-interface-design): the classic case of health and ammo living on the suit and weapon, credit: Visceral Games, via HUDS+GUIS
- [Video: Designing Dead Space's immersive user interface](https://gamedeveloper.com/design/video-designing-i-dead-space-i-s-immersive-user-interface): GDC talk on the RIG, bench and inventory as in world objects, credit: Dino Ignacio, via Game Developer
- [Blade Runner 2049](https://territorystudio.com/project/blade-runner-2049/): LAPD, Wallace and spinner screens with an organic, lo-fi feel that matches our neon dusk, credit: Territory Studio
- [Oblivion GFX](https://gmunk.com/OBLIVION-GFX): clean, high contrast cockpit and light table interfaces, a model for crisp holo panels, credit: GMUNK
- [Runner's Vision in Mirror's Edge Catalyst](https://ea.com/news/runners-vision-in-mirrors-edge-catalyst): how route highlights are painted into the world, a guide for parkour hints, credit: EA DICE (ea.com)
- [Mirror's Edge Catalyst FUI: Conglomerate](https://exanimus.artstation.com/projects/lK8XV): in world screens with dark grounds, bright data and rounded minimal shapes, credit: Mikael Nellfors (ArtStation)

## D. Stencil and Signal Typography

The type system that ties the wrist menu, the HUD and the facility signage together. Condensed DIN style sans serif for data, stencil cuts for unit and sector markings, a mono face for numbers, and strong grid alignment with chevrons, hazard bars and corps marks. Each corp gets its own accent but shares the same military grammar.

Palette: #1c1f23 field black, #e8e4da off white, #8a8f94 steel grey, #ffb02e hazard amber, #ff2a3a Kestrel red, #2a7bff Bastion blue

Materials:
- On screens: flat type with a hairline grid, no bevels or glow on text, glow only on lines and icons.
- On walls and kit: sprayed stencil paint with overspray, chips and rain streaks, matching the menu fonts exactly.
- Small print labels and warning plates in etched or screen printed finish on metal and polymer.

References:
- [Vtg Stencil DIN fonts](https://www.behance.net/gallery/36417149/Vtg-Stencil-DIN-fonts): DIN 1451 based stencil family with weathered variants, ready made for sector markings, credit: Behance project
- [PF DIN Stencil](https://www.behance.net/gallery/PF-DIN-Stencil/701067/): a clean stencil cut of DIN with notes on military stencil history, credit: Panos Vassiliou (Behance)
- [Marathon (2026) typography](https://fontsinuse.com/uses/67879/marathon-2026-video-game-1): screenshots and the typefaces behind a bold graphic shooter UI, credit: Fonts In Use
- [Call of Duty: Modern Warfare 3 typography](https://fontsinuse.com/uses/69215/call-of-duty-modern-warfare-3-video-game): a custom typeface rooted in military vernacular shown across HUD and menus, credit: Fonts In Use
- [Bungie Marathon Art Blast](https://magazine.artstation.com/2026/06/bungie-marathon-art-blast/): labels, markings and graphic hierarchy used as worldbuilding, credit: ArtStation Magazine
- [Halo Infinite](https://atomhawk.com/halo-infinite): hundreds of emblems, nameplates and icons in one consistent military sci-fi system, credit: Atomhawk

## Pick list

- [ ] A. Field Issue Wrist Unit
- [ ] B. Power Armor Visor
- [ ] C. Diegetic World Screens
- [ ] D. Stencil and Signal Typography

Notes:
