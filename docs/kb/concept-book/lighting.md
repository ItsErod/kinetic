# Lighting

This page sets how Blackwater Ridge is lit: team red on the west side and team blue on the east, a rainy neon dusk outside, volumetric fog and light shafts, wet reflections, and a clear contrast between cool overcast skylight, warm sodium and amber practicals, and crisp cyan holo emitters. Every light has a physical fixture. Pick one direction (or a blend) to guide the first lighting passes in Godot 4.

## A. Split Front

The map is lit as two territories. The west half takes warm red practicals and red emissive strips (Kestrel), the east half takes cool blue (Bastion), and the middle stays neutral under grey skylight so players always know which side they are on. Team colour comes from fixtures that exist in the world (door frames, lane lights, spawn gates), never from coloured ambient fill, so concrete stays mid-low and neutral. The contrast peaks at the centre line, where red and blue spill meet on wet floors.

Palette: #ff2a3a team red, #2a7bff team blue, #5a5e63 neutral concrete, #9aa3ab overcast skylight, #1a1d22 deep shadow, #f2a900 amber hazard

Materials:
- Emissive strips set into chamfered steel channels, with the housing visible when the light is off.
- Semi-gloss painted concrete floors that throw a soft, broken team-colour reflection without turning into mirrors.
- Matte wall finishes near spawns so team spill reads as a gradient, not a hot spot.

References:
- [Color theory in level design](https://developer.valvesoftware.com/wiki/Color_theory_(level_design)): colour harmony, mood palettes and using colour and light to make a focal point, credit: Valve Developer Community
- [Behind the wall: modernizing maps in Rainbow Six Siege X](https://toronto.ubisoft.com/behind-the-wall-modernizing-maps-in-rainbow-six-siege-x/): a competitive shooter lighter on balancing mood against player visibility, credit: Yuki Kato via Ubisoft Toronto
- [The creation of Mirror's Edge Catalyst levels](https://80.lv/articles/the-creation-of-mirrors-edge-catalyst-levels): colour used to guide players and tell districts apart, the same job our team colours do, credit: Linnea Harrison via 80 Level
- [Sci-fi environment: building light and dark](https://80.lv/articles/sci-fi-environment-building-light-and-dark/): a dominant blue mood with orange and red accents and a top-down key, credit: Robin Tran via 80 Level
- [Lighting Studies: SciFi Corridor, OrbitStation](https://edwinvg.artstation.com/projects/lRzBQe): low-light interior that uses contrasting colours to pull the eye, credit: Edwin Vargas Cortés
- [Sci-Fi Space Craft Landing Scene](https://chrisjmitchell.artstation.com/projects/1NlWKq): a single red point light cutting through rain and fog, a good model for a team-coloured practical outdoors, credit: Chris J Mitchell

## B. Sodium Rain Dusk

The exterior hour: a cold, wet overcast sky going dark while warm sodium lamps on poles and walls come on. The yards, perimeter and rooftop sit in this orange-against-blue split, with team colour only at gates and emitters. Sodium gives the facility a worn, real, slightly uncomfortable feel, and it makes the cyan holo and team lights read as clean and deliberate by contrast.

Palette: #ff9a2e sodium orange, #c9741f sodium falloff, #6f8496 dusk skylight, #2f3a45 cold shadow, #24272b wet concrete, #ff2a3a team red, #2a7bff team blue

Materials:
- Sodium fixtures as real hardware: cobra-head poles, caged wall packs and bell housings, with lamp glow visible in the lens.
- Rain-wet concrete and asphalt with roughness breakup so sodium streaks stretch in long vertical reflections.
- Fine rain particles and drips lit by the lamps, kept close to the fixtures.

References:
- [Roger Deakins on lighting Sicario](https://theasc.com/blog/the-film-book/sicario-interview-with-roger-deakins-asc-bsc): fabricated practical top lights gelled to mimic sodium, plus a magic-hour rooftop lit by natural dusk alone, credit: American Cinematographer (ASC)
- [Sodium-vapor lamp](https://en.wikipedia.org/wiki/Sodium-vapor_lamp): how real sodium lamps work and why their light is so orange, credit: Wikipedia
- [How to set your white balance for the most common types of streetlights](https://petapixel.com/2016/12/16/set-white-balance-common-types-streetlights/): how sodium, mercury vapour and metal halide light actually look on camera, credit: PetaPixel
- [Streetlights glowing through thick fog at night](https://unsplash.com/photos/streetlights-glowing-through-thick-fog-at-night-slxbOhSFwYI): a real photo of lamp glow blooming in heavy fog, credit: Sergey Nikolaev via Unsplash
- [The use of warm orange lighting and why?](https://www.rogerdeakins.com/?p=215425): Deakins explains that colour is always motivated, for example warm "sunlit" interiors set against cold exteriors, credit: Roger Deakins forum
- [Blade Runner 2049: Las Vegas](https://vfxblog.com/2018/01/31/blade-runner-2049-las-vegas-framestore): how the orange, hazy Las Vegas shots were built with real reference and heavy volumetric atmosphere, credit: Richard R. Hoover (Framestore) via vfxblog
- [The Color of the Future: Roger Deakins on Blade Runner 2049](https://filmmakermagazine.com/?p=103272): how the colour looks were made on set with gels and filters, and which fixtures were used, credit: Filmmaker Magazine

## C. Haze and Shafts

Inside the big concrete halls, light is something you can see. Volumetric fog fills the hangar and kill house galleries, and hard shafts fall from slot windows, roof grilles and moving top lights, so the architecture is drawn in light. Shafts and fog also give players depth cues across long sightlines. The approach follows Deakins: the light seems to come from real sources, sometimes moving, and the fog stays thin enough to keep enemies readable.

Palette: #b9c3cc cool shaft, #7f8a94 fog grey, #3a3f45 hall concrete, #15181c deep shadow, #ffd28a warm shaft, #2a7bff team blue spill

Materials:
- Fog volumes placed per room, denser near the floor and around fixtures, thinner on key sightlines.
- Slot windows, grilles and louvres modelled with real thickness so the shafts they cast are crisp and believable.
- Dust motes and drifting particles only in shafts, never across the whole space.

References:
- [Deakins on Blade Runner 2049](https://theasc.com/articles/deakins-blade-runner-2049): moving sunlight patterns in windowless interiors and water caustics on ceilings, credit: American Cinematographer (ASC)
- [Lighting Blade Runner 2049](https://arri.com/news-en/lighting-blade-runner-2049-): the fixtures behind those interiors, from a coffered ceiling of SkyPanels to rings of Fresnels simulating a moving sun, credit: ARRI
- [Volumetric fog and fog volumes in Godot 4.5](https://docs.godotengine.org/en/4.5/tutorials/3d/volumetric_fog.html): the engine feature we will actually use for fog, fog volumes and per-light scattering, credit: Godot Engine documentation
- [Volumetric fog in Unreal Engine](https://dev.epicgames.com/documentation/en-us/unreal-engine/volumetric-fog-in-unreal-engine): good notes on scattering, per-light intensity, stronger shafts without heavy fog and fast-light trails, credit: Epic Games documentation
- [Lights and color in cyberpunk environments](https://80.lv/articles/lights-and-color-in-cyberpunk-environments): neon setup plus a cheap fake volumetric made from a cone mesh, useful where real fog costs too much, credit: Michał Baca via 80 Level
- [Listening Station 09 Concept](https://alexdunstan.artstation.com/projects/WBWvYN): simple brutalist silhouette carried by atmosphere, particles and wind, credit: Alex Dunstan

## D. Wet Neon and Holo Practicals

Close up, the facility glows from its fixtures: cyan holo emitters on tables and signs, amber hazard beacons, small neon and LED tubes over doors, all reflected in wet floors and puddles. Every light is a prop first, with a housing, lens and cable, and the light it throws is shaped by that prop. Cyan stays crisp and technical, amber stays warm and functional, and the team colours sit on top as the loudest accent.

Palette: #19d3e6 cyan holo, #0b6f7a holo shadow, #f2a900 amber beacon, #ff7a1a sodium accent, #121417 wet black, #ff2a3a team red, #2a7bff team blue

Materials:
- Holo projectors as real hardware (housing, lens ring, heat vents) with an additive, slightly flickering projection above.
- Puddle masks and wetness maps that lower roughness on floors and drive sharp reflections of signs and team lights.
- Neon and LED tubes in steel channels with diffusers, chipped paint on the mounts.

References:
- [the back alley](https://skiegraphicstudio.artstation.com/projects/lGoVnG): a rainy night alley lit by flickering neon over wet surfaces and worn signs, credit: Daniele Gasparini
- [Learn how to create a rainy scene with neon lights in UE5 and Maya](https://80.lv/articles/learn-how-to-create-rainy-scene-with-neon-lights-in-ue5-maya/): breakdown of neon lighting and puddle effects in a rainy scene, credit: Alena Tikhomirova and Boris Otkhmezuri via 80 Level
- [Rainy Day: open scene lighting and wet material](https://80.lv/articles/rainy-day-open-scene-lighting-wet-material-001agt): night lighting, post-processing and a practical trick for wet surfaces, credit: Branimira Yordanova via 80 Level
- [Hologram Table](https://sclong.artstation.com/projects/nRBAK): a hero hologram table prop built as a physical fixture with projected holograms, credit: Chase Long
- [Blade Runner 2049 screen graphics](https://territorystudio.com/project/blade-runner-2049/): how in-world screens and interfaces carry light and colour (monochrome Wallace screens versus older tech), credit: Territory Studio
- [Blade Runner 2049: Designing the Future](https://theasc.com/articles/blade-runner-2049-designing-the-future): why the film used LED lighting in place of neon, useful for our modern fixture choices, credit: Noah Kadner, American Cinematographer (ASC)

## Pick list

- [ ] A. Split Front
- [ ] B. Sodium Rain Dusk
- [ ] C. Haze and Shafts
- [ ] D. Wet Neon and Holo Practicals

Notes:
