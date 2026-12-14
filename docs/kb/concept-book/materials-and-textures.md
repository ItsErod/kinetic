# Materials and Textures

This page sets the surface language for KINETIC: how concrete, painted and brushed steel, polymers, rubber, glass and emissive trim should look under realistic lighting in Blackwater Ridge. Everything is PBR, clean in form and readable at a distance, with wear that tells a story (chipped paint, scuffs, scorch, rain streaks) instead of noise. The references are real material studies and texturing breakdowns from Substance, Megascans, Polycount and ArtStation artists.

## A. Monolith Concrete

Monumental poured concrete for the facility shell: board formed walls, tie hole grids, fine micro pitting and long rain stains running down from ledges. Values stay mid to low grey so team lights pop, and large surfaces break up with subtle tone shifts, not busy grunge. Think Blade Runner 2049 brutalism and Control, scaled for a training base.

Palette: #2b2e33 wet concrete, #55585c cast concrete, #7d7f80 dry concrete, #a3a29c sunbleached concrete, #3a3630 rain streak, #c8c4b8 fresh patch

Materials:
- Base concrete with micro pitting and air holes in the normal map, roughness slightly lower in the pits so wet passes read.
- Formwork board lines and evenly spaced tie holes as a trim or decal layer, never baked into every tile.
- Vertical rain staining and efflorescence driven by world space masks under ledges and vents.
- Damage decals (spalling, exposed rebar, bullet scars) placed by hand at gameplay hot spots.

References:
- [Control: How a Single Senior Artist Built a Brutalist Material Library](https://www.adobe.com/products/substance3d/magazine/control-how-one-senior-environment-artist-created-entire-brutalist-material-library): how Remedy built a whole brutalist concrete set from reusable Substance nodes, credit: Miro Vesterinen, Adobe Substance 3D Magazine
- [Béton brut](https://en.wikipedia.org/wiki/B%C3%A9ton_brut): the real architecture idea behind raw concrete that keeps its formwork marks, credit: Wikipedia
- [Concrete: Photogrammetry based Environment Texture](https://gbaran.artstation.com/projects/Ga0Ey3): macro scan of a flat concrete wall, the target for micro pitting detail, credit: Grzegorz Baran (ArtStation)
- [Weathered Matte Panel with Tie Hole Concrete Texture](https://www.poliigon.com/texture/concrete-panels-weathered-002/5184): board form panels with tie holes, mottled stains and fine pitting, credit: Poliigon
- [World in Concrete: Using Megascans Materials Smartly](https://80.lv/articles/003qxl-world-in-concrete-using-megascans-materials-smartly): minimal concrete scenes built by reusing a few scanned materials well, credit: Vladimir Somov, 80 Level
- [A Realistic Damaged Concrete Material Made With Substance 3D and UE5](https://80.lv/articles/a-realistic-damaged-concrete-material-made-with-substance-3d-ue5): a randomisable concrete damage decal for holes and debris, credit: Victor Hermosa, 80 Level

## B. Painted and Brushed Steel

Weathered steel for doors, gantries, railings, crates and armor plates. Painted steel in muted greys and corps colours, chipped on edges to show bare metal; brushed steel on handles, bezels and machined parts with a directional highlight. Wear is concentrated where hands, boots and gear actually touch.

Palette: #3b4046 gunmetal, #5e646b painted grey, #8a8f94 brushed steel, #b8bcc0 bare edge, #6b3a2a light rust, #ff2a3a Kestrel paint, #2a7bff Bastion paint

Materials:
- Painted steel as a two layer material: paint over metal, with an edge wear mask revealing bright bare metal on chamfers.
- Brushed steel with fine directional streaks in roughness, optionally anisotropic on hero props.
- Panel lines, rivets and stencils as trim sheets and decals so modular kits stay clean.
- Correct PBR values: raw metal in the metallic channel, paint and dirt as dielectric on top.

References:
- [Painted metal smart material](https://daanmeysman.artstation.com/projects/YeaPDY): sci-fi painted metal with generated edge wear, dirt and panel lines, credit: daanmeysman (ArtStation)
- [Painted Metal Material](https://andreariccardi.artstation.com/projects/QzmB2B): procedural painted metal with age and wear sliders for cracks, dirt and rust, credit: andreariccardi (ArtStation)
- [Brava Metal Panels: Substance Designer](https://kumodot.artstation.com/projects/2EJ5Y): fully procedural metal panels, useful for wall and floor plating, credit: kumodot (ArtStation)
- [Metal Edge Wear generator](https://experienceleague.adobe.com/en/docs/substance-3d-painter/using/effects/generators/metal-edge-wear): the standard Painter tool for chipped edges from baked mesh maps, credit: Adobe Substance 3D documentation
- [Apex Legends: Texturing the Battle Royale Phenomenon of 2019](https://www.adobe.com/products/substance3d/magazine/apex-legends-texturing-battle-royale-phenomenon-2019.html): how the Titanfall team textures weapons and characters with a custom PBR guide, credit: Respawn Entertainment, Adobe Substance 3D Magazine
- [The PBR Guide: Part 2](https://www.adobe.com/learn/substance-3d-designer/web/the-pbr-guide-part-2): map by map rules for metal and roughness values, our baseline for correct steel, credit: Allegorithmic (Adobe)

## C. Operator Kit: Polymer, Rubber and Glass

The materials closest to the camera: polymer weapon bodies and magazines, rubber grips and straps, glass optics and helmet visors. Polymers are matte to satin with subtle texture, wearing to a lighter sheen on high points; rubber stays darker and dustier; glass is clean and reflective with a few scratches and a coated lens tint. Emissive team strips sit under smoked covers on visors, shoulders and chest rigs.

Palette: #1e2124 black polymer, #4b4a43 olive polymer, #2a2b2d rubber, #10161c lens coating, #36e0ff cyan emissive, #ff2a3a team red strip, #2a7bff team blue strip

Materials:
- Polymer with a fine stipple or moulded texture in the normal map, roughness lowered on worn edges where hands rub.
- Rubber grips and seals with a dusty cavity mask and slight shine on contact points.
- Glass optics and visors using transmission or a reflective tinted shader, with a thin scratch and smudge layer.
- Scorch and melt on polymer near muzzles and vents, kept small and specific.

References:
- [Visualizing Lifelike Beaten-Up Drum Mag in 3ds Max and Substance 3D](https://80.lv/articles/visualizing-realisitic-wear-on-a-polymer-drum-mag-in-3ds-max-and-substance-3d): layered polymer wear and a transparent lid, ideal for magazines and weapon bodies, credit: Eric Correia, 80 Level
- [AAA-Quality Texturing Process Behind DBAL-B2 Laser Gun](https://80.lv/articles/how-to-texture-worn-out-dbal-b2-laser-gun-in-substance-3d-painter): scratches, grime and dust stacked on a polymer and metal attachment, credit: Deepak Gollar, 80 Level
- [Creating EOTECH EXPS3 and G45 Scopes in 3D](https://80.lv/articles/see-how-you-can-make-eotech-exps3-g45-scopes-in-3d): how lens glass and refraction were set up for real optics, credit: Ayush Banik, 80 Level
- [Designing a Sci-Fi Helmet](https://80.lv/articles/designing-a-sci-fi-helmet): glossy black visor glass with dirt, bevel detail and emissive lines, a direct match for our team visors, credit: Héctor Sanz D'Ors, 80 Level
- [How to Sculpt Surface Damage and Wear on a Sci-Fi Prop](https://80.lv/articles/how-to-sculpt-surface-damage-and-wear-on-a-sci-fi-prop): a Blade Runner inspired prop that mixes metal, glass and plastic with readable wear, credit: Dragoslav Vugdelija, 80 Level
- [Burnt Plastic Material](https://80.lv/articles/check-out-this-realistic-burnt-plastic-material-made-with-substance-3d): burned, melted and scraped plastic, a reference for scorch on polymer, credit: Lee Borrer, 80 Level
- [The Rubber Hits the Road on Substance 3D Assets](https://www.adobe.com/products/substance3d/magazine/the-rubber-hits-the-road-on-substance-3d-assets): parametric rubber materials, a starting point for grips, seals and boot soles, credit: Adobe Substance 3D Magazine

## D. Rain Slick Neon Dusk

The surface states that sell the mood: wet floors with puddles that mirror team lights, rain beading on glass, and clean emissive trim strips built into modular walls. Wetness lowers roughness and darkens albedo, puddles sit in real low points, and every emissive strip has a housing and a falloff. This is the layer that makes the neutral materials above come alive at night.

Palette: #15181c night asphalt, #2b2e33 wet concrete, #46505a puddle reflection, #ffb02e sodium practical, #36e0ff cyan trim, #ff2a3a team red trim, #2a7bff team blue trim

Materials:
- Global wetness parameter that darkens albedo and lowers roughness, with puddle masks from height.
- Animated raindrop ripples on floors and drops running on glass and visors.
- Emissive trim sheet strips in recessed steel channels, with a diffuser texture so they do not read as flat colour.
- Reflections from real light fixtures, never from emissive alone.

References:
- [Wet Stone Floor: 100% Substance Designer](https://robw.artstation.com/projects/JZ0PA): procedural wet floor with puddles and cracks just after rain, credit: Robert Wilinski (ArtStation)
- [Wet Cobblestone Floor I Material Study](https://polycount.com/discussion/215947/wet-cobblestone-floor-i-material-study): Polycount material study of a rain soaked floor rendered in Marmoset, credit: Polycount forum thread
- [Real-Time Rain Material Within Unreal Engine](https://80.lv/articles/setting-up-rain-materials-in-substance-designer/): tileable raindrop textures animated on glass, useful for windows and visors, credit: Cem Tezcan, 80 Level
- [Sci-Fi Corridor: Trim Sheet and Lighting Study](https://grantasourus.artstation.com/projects/Xnv0Jn): one trim sheet corridor shown in several lighting variants, a model for emissive strips, credit: Grant Hall (ArtStation)
- [Trim Sheet Sci-Fi Environment](https://plin.artstation.com/projects/Ge3kRa): a full space built from modular trim sheet assets in Unreal, credit: plin (ArtStation), concept by Yurev Stanislav
- [Blade Runner 2049 (2017) stills](https://screenmusings.org/movie/blu-ray/Blade-Runner-2049/pages/Blade-Runner-2049-1503.htm): film stills with palette notes for wet concrete, haze and neon under Roger Deakins lighting, credit: Screenmusings

## Pick list

- [ ] A. Monolith Concrete
- [ ] B. Painted and Brushed Steel
- [ ] C. Operator Kit: Polymer, Rubber and Glass
- [ ] D. Rain Slick Neon Dusk

Notes:
