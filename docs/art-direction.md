# Art direction guide

Working title: `dune-city`. Written 26 December 2026.

**The brief**
- Art style, lighting and camera feel come from the Dune films (2021, 2024, 2026) and nothing else.
- Frostpunk 2, Cities: Skylines 2 and Dune: Spice Wars only set the bar for detail and sharpness. Frostpunk 2 is the main one.
- Semi-photoreal, not photoreal. 4K at 60 fps on an M2 MacBook Air (8-core GPU, 8 GB) driving a 4K screen.
- No light bakes when something changes, and no ray tracing. A new building must look right as soon as it is imported.
- The two lines above hold for the **Standard** setting, which is the default and which every change is judged by. The **Ultra** setting (section 13) is for strong graphics cards and is free of them.
- Built from scratch. No code or assets from earlier projects.

Labels: **[film]** comes from an interview or article, **[measured]** was sampled from film frames, **[ours]** is a decision or estimate for this game.

---

## 1. The look in six rules

1. **One color family.** Everything in the city sits in a narrow band of warm beige. Contrast comes from light and shadow, not from hue.
2. **The sky is almost white, never blue.** It is the brightest thing on screen and the land fades into it.
3. **One hard sun.** Big sloped planes are either lit or in shadow, with crisp edges between.
4. **Shadows are warm brown, never black or blue** (daytime).
5. **Massive, plain, sloped.** Large quiet surfaces, with fine detail packed into slots, seams and edges.
6. **People are tiny.** Every important view has something human-sized in it to give the scale.

## 2. Light and color

### Daytime, the default

Sampled from the Arrakeen city and Residence shots [measured]:

| Element | Colors | Notes |
|---|---|---|
| Sky | `#efede4` `#c5c6c0` | About 5% saturation, slightly yellow |
| Sunlit stone and sand | `#e3cfb9` `#ceb79f` `#c1a88f` | |
| Mid tones | `#b19d8b` `#9e8771` | |
| Shadow | `#7f6b5a` `#564b42` | Warm |
| Deepest shadow | `#36312d` | The darkest large area; not black |
| Distant mountains | `#939188` | Haze pulls color out before it lightens |

Nearly all of it falls between hue 25° and 33° with 13–32% saturation. That range is the test: if a new asset falls outside it, it needs a reason.

What the filmmakers did [film]:
- Asked for hot, hazy skies with no blue. A preset look removed blue from the sky and softened overexposure.
- Avoided a single flat color by adding faint reds and blues, such as veins in the sand walls.
- Put the finished picture onto real film stock and scanned it back, which added soft glow around highlights, fine grain and slight softness.
- Added a skip-bleach style treatment for Arrakis.

What that means in the game [ours]:
- Sun: warm white, 35–50° high by day so slopes and slots cast readable shadows. Never directly overhead.
- Fill light: pale warm sky from above, sand-colored bounce from below. This is what keeps shadows brown.
- Haze: distance fog that ends at the sky color, thicker near the ground.
- Finish: soft highlight rolloff, faint warm glow on bright edges, fine grain. No lens dirt, no color fringing. Grain can be turned off.

### Other times and moods

All sampled from the films [measured]. Each is a preset of sun, sky, haze and grade, so they blend at runtime with nothing to bake.

| Preset | Colors | Used for |
|---|---|---|
| Low sun | `#7e634a` `#543929` `#3c291f` | Dawn and dusk; long shadows, small pale sun disc |
| Dust | `#674930` `#593d28` `#3d2b20` | Coriolis storms; shapes reduced to silhouettes, lamps glowing orange |
| Eclipse | Saturated orange sky, near-black shapes (by eye) | Rare events only, so it stays special |
| Night | `#0b1011` `#232826` `#3a433f` | Cold green-gray; the only time the city is not warm |
| Night fire | `#1f0f09` `#4b2b16` `#aa7e55` | Raids and burning spice |
| Interior gold | `#5f340a` `#ae6f19` `#cf8d23` | Sietch views, desert-people screens |

## 3. The city

### Why it looks the way it does [film]

These rules can become game rules.

| Film logic | In the game |
|---|---|
| The city sits in a bowl of mountains because worms can't cross rock | Rock is the buildable land; open sand is dangerous |
| Walls slope so extreme wind passes over | No tall vertical boxes; exposed districts take storm damage |
| Thick walls hold coolness and moisture | Building mass affects water loss |
| No direct sun indoors; light wells bounce it in | Dark slots and shafts replace windows |
| Stone is cut from the quarry, like the pyramids | Quarrying is an early industry |
| Size is there to make people feel small, a colonizer's show of force | Ruling buildings tower over housing |

Influences named by the production designer: ziggurats, Egypt, Maya and Aztec building, wartime bunkers, Brazilian brutalism, and Carlo Scarpa for the fine detail.

### What the city shots show

- **A carpet, not a skyline.** Low, dense, flat-roofed blocks, packed so tightly that streets read as dark cracks.
- **A few huge landmarks** break it, each many blocks long.
- **Natural rock pushes up through the city**, and a long wall closes off the desert side.
- **Long straight walls and raised channels** cut through the blocks and organize them.
- **Rows of deep parallel slots** on sloped faces are the signature detail.
- **Sand gathers** on ledges and against walls. Thin dust drifts between blocks.
- Almost no green. A single row of palms is a display of wealth in water.

The film's team built Arrakeen as a **library of blocks, houses, walls and mid-size buildings**, plus a few hero buildings, and assembled the city from it. We do the same.

### Growth stages [ours]

1. Survey camp: tents, a landing pad, machinery on bare rock.
2. Settlement: small cut-stone blocks with gaps between them.
3. Dense quarter: blocks merge, roofs connect, streets become cracks.
4. Monumental: slotted slopes, walls, plazas, one landmark per district.

Part Three adds later-era cues without repeating its story: a huge fortress-temple with an inverted pyramid and water around it, and labyrinth housing in stamped, baked ceramic instead of cut stone. The second is a natural upgrade from hand-cut to mass-produced housing.

### Rival cultures

| Culture | Shape | Material and light |
|---|---|---|
| Ruling house | Sloped, stepped, slotted stone | Pale beige, hard sun |
| Industrial rival | Bulging, ribbed, insect-like | Glossy black molded plastic, cold white light |
| Desert people | Carved into rock, almost invisible from above | Sandstone, murals, gold light |
| Imperial | Perfect geometry, folding metal | Polished, reflective |

The game uses its own names, symbols and building designs. We take the logic and the light, not copies of film assets.

## 4. Desert, spice and worms

- **Dunes:** soft S-curves with one sharp crest, lit side `#c3b39c`, shaded side `#927d65`. Fine ripples appear only up close.
- **Think of an ocean:** the designers treated dunes as sea and rock as islands. The planet map should read that way too.
- **Worm sign:** sand ripples like water, then a moving ridge, then a funnel-shaped collapse. The worm itself is seen rarely and never fully.
- **Spice:** a faint rust-orange tint with a fine glitter in the sand. No article I read describes its color, so this is our choice.
- **Harvesters:** modeled on ticks and about 120 m tall in Part Two. Dark against pale sand, with a dust plume visible from the city.

## 5. Camera

- Normal play: 35–45° down, with a long lens so the city looks stacked and dense.
- Pull back: haze grows, and mountains and open desert close the frame.
- Push in: down to roof height, where people, awnings and dust become visible.
- Cinematic mode: hides the interface, wide frame, slow drift.

## 6. Detail target: what to take from the games

| Game | Take | Leave |
|---|---|---|
| Frostpunk 2 | Dense districts that read as one texture from afar and as real buildings up close; clear map overlays that recolor whole districts | Blue-and-orange palette, thousands of glowing windows |
| Cities: Skylines 2 | Roads, zoning and simulation depth | Its rendering approach (below) |
| Dune: Spice Wars | Mixing plateaus, craters, cliffs and dunes so the desert never gets dull; strong shadows for readability | Cartoon proportions and bright colors |

**The conflict to solve:** a one-color city is beautiful but hard to read. So the world stays beige, and information lives in overlays, outlines and the interface. Turning on an overlay grays the city slightly and tints whole districts.

**Interface** (the user asked for the films' style on 2026-12-27, which replaces the earlier flat look):
- Every panel is a block of dark stone with sloping sides (`Slab`, drawn by `shaders/slab.gdshader`): the top bar hangs like a lintel, the toolbar stands like a plinth, the start menu is a pylon.
- What is chosen is a niche lit from inside (`Niche`). Light leaking in along an edge marks a message: bone, orange or red by how urgent it is. One accent, spice orange.
- Headings are wide, thin capitals (Futura from the system). Text and numbers are Avenir. On the Mac Godot only gets the first cut of a font family, which for Avenir Next is the bold one, so don't use that.
- Glyphs are stencils with the buildings' own sloped shapes (`art/icons.py`). The frieze and the emblem (the worm's mouth as a sun) are carved from the game's own models in Blender (`art/relief.py`).
- Milestones: sunlight moves along the frieze as the city grows from camp to capital.
- Interface size (80 to 130%) is a setting. Bars that get too long first lose glyphs or cell width, then stop growing.
- Cost at 4K in a short run: bars about 0.25 ms, the milestone panel about 0.8 ms (`bench=ui`).

## 7. How it runs at 4K 60

The whole frame has 16.7 ms. Two warnings from the references:
- In a late-2023 analysis of Cities: Skylines 2, shadows took almost half the frame and about 72% of draw calls, and small props had tens of thousands of vertices with no simpler version for distance.
- Frostpunk 2 averages about 64 fps at 4K on an RTX 4090, with upscaling. We can match its **density and art quality**, not its technology.

This style is cheaper to draw than either: one material family, almost no glass, one sun, and haze that hides the distance.

### Rendering plan [ours]

| Part | Approach |
|---|---|
| Resolution | Draw the 3D world at 75% of 4K, falling to 50% when hot, enlarged plainly (MetalFX is crisper but costs more power); interface at true 4K |
| Sun | One live light with 4 shadow layers at fixed distances; only the needed ones do work |
| Soft shading in corners | Worked out live from a height map of the city; no bake |
| Bounce light | Faked with sand-colored light from below |
| Buildings | Shared stone material; each block of the city drawn as one batch |
| Distance | Four versions per model, plus a light one used only for shadows |
| Haze | Simple height and distance fog; dust as a few soft sheets |
| People and vehicles | Drawn in batches, animated on the GPU, only near the camera |
| Memory | Under 2.5 GB in total, because the Mac has 8 GB shared |

### The film finish [measured]

Rebuilt on 26 December from 29 frames of both films, as numbers only (compressed 1920-wide stills, so grain figures are estimates). One lookup table per time of day (`art/grade.py`); compare pictures with `art/filmcheck.py` and `art/graincheck.py`.

- **What the filmmakers did [film]:** a skip-bleach style grade with the shadows opened back up and the color taken out of the highlights, then a pass through very fine-grained film for glow around highlights, slight softness and flicker ([No Film School](https://nofilmschool.com/Learn-From-The-Color-Of-Dune), [American Cinematographer](https://theasc.com/article/dune-hybrid-finishing-digital-to-film-and-back/)).
- **Contrast:** Part Two goes further than Part One, near-black brown up to near-white. We sit between them. Darkest 5% and brightest 5% of the main day view: `#342c25`, `#e3dbcf`; a Part One city frame: `#362e27`, `#e3dbd0`.
- **Color** is strongest in the darker mid tones and fades to cream above about 80% brightness.
- **Night is dim gray-teal moonlight with deep orange fire**, never blue.
- **Grain:** Part One about 1.9 out of 255 in shadows and mid tones, Part Two about half that, both nearly none in bright areas. Ours is 1.0 to 1.7 and fades the same way. It goes on soft light and haze, barely on direct sun (`grain_soft`, `grain_sun`).
- **Halation:** a warm glow from bright areas into the dark beside them. It is Godot's own glow with an orange tint (`_halation`), so the tint is free.
- **Flicker** of 0.4%, 24 times a second. No gate weave: moving the picture even slightly would make rooftop edges shimmer.
- **Cost of all this together:** about 0.1 ms.

### Settings menu

Esc opens it (`scripts/settings.gd`, saved in `user://settings.cfg`): display, resolution, FPS cap, graphics (Standard or Ultra), film grain, FPS counter, interface size, and whether danger slows the game down. Defaults, chosen by the user: Auto resolution, unlimited FPS, Standard graphics. Auto aims for the FPS cap; with no cap it only steps down below 60 fps or when macOS reports heat. `bench=menu` tests every choice. No long run has been done with unlimited FPS, which uses more power than the 60 fps runs below.

### How detail stays cheap

- Windows and doors are flat faces that the shader cuts real depth into, including where the sun would reach inside.
- Every face knows its own size, so edges look worn and rounded without extra triangles.
- Parts under a pixel wide are dropped from about 260 m. This mattered most: tiny triangles cost far more than their number suggests.
- **No triangle nobody can see.** `tidy()` in `art/kit.py` looks out from up to 49 points on every face and drops the ones buried in their neighbours: a fifth of all building triangles, almost half of the Citadel's.
- **Edges know what they do.** The same pass notes for each edge whether the stone ends (worn, now and then chipped), runs on, or meets another face in an inner corner (shade and dirt). Wear used to run along every edge, inner corners too.
- **Fine carving costs no triangles.** `surface.gdshaderinc` cuts rows of small slots, pairs of long cuts and upright joints into some big walls; about one in five stays plain. Three strengths by distance (`stone`, `stone_mid`, `stone_far`); what a weaker one lacks has faded out where it takes over.
- Keep wear soft. A first try with strong chips and stains made the city look like a ruin; the films' walls are clean and massive.
- **Versions fold into each other.** Before a building swaps to a simpler version, the parts that version lacks slide flat (each corner knows where it goes, `fold` in `art/kit.py`). The ground slides onto its coarser mesh, and palms share pixels between two versions. Nothing should pop when zooming.
- People have three outfits and three distance versions. 6,000 of them cost about 0.3 ms.

### Measured on the M2 Air, 26 December 2026 [measured]

Test scene: about 4,500 buildings, one rock shelf, 6,000 people, drawn at 1440p and upscaled to 4K off-screen. The simulation does not exist yet, so nothing here includes it.

| View | Average | Slowest 1% | Draw calls | Triangles |
|---|---|---|---|---|
Look pass of 26 December, timed in turn with the version before it:

| View | Before | Now |
|---|---|---|
| Normal play | 11.3 ms | 10.9 ms |
| City from the desert | 12.2 ms | 12.2 ms |
| Palace up close | 11.9 ms | 10.8 ms |
| Street | 10.8 ms | 10.3 ms |

Not compared with the old version: desert 12.0, whole map 12.0, plaza 10.4, rooftops 9.6, crowd 9.1 ms.

These are short runs. **Long runs are slower**, and those are what count:

| 10 minutes, camera always moving, capped at 60 | Result |
|---|---|
| First version | 60 fps for a minute, then as low as 35, mostly 45 to 58 |
| Cheaper shaders plus automatic resolution | 57 to 60 fps throughout; 3D between 1440p and 1080p |
| After the look pass | 59 to 60 fps, except minutes 3.5 to 5: lowest half-minute 44 fps, while the Mac was also busy with other work |
| Look pass, 4 minutes, Mac left alone | 57.7 to 60 fps |
| Version before it, 4 minutes, straight after | 51.7 to 60 fps |

The 3D resolution steps down when frames run late and back up after a calm spell (`govern()` in `main.gd`). The interface should stay at full 4K.

**The slow spells are a temperature limit on the whole chip** (26 December). First clean nine-minute run came after the stored sunlight below; real play still has to confirm it. During a slow spell macOS reports its graphics temperature limit (`SLOWCLTM`, `art/gpu_why.py`); its power-supply and lost-performance counters stay clear. It adjusts second by second, so a spell can last 10 seconds or many minutes. Seen in the worst form: chip clock at its lowest and idle half the time.

What the measurements say (one run each, everyday apps open, so treat them as rough):

- Before a drop the chip used 9 to 15 W and its processor cores were at 102 to 106 C. Held down by the limit, it settled at about 6 to 7 W. That is the budget for long play, **shared with every other open app**.
- With no game running the chip already used 1.6 to 5 W, depending on the browser and other apps.
- In a one-minute run at the lowest level (`art/energy.py`) the chip used about 8 to 11 W: about 2.4 to 4 W graphics and mostly 0.3 to 0.7 W for the game's own processor work. The rest is other apps, the system and memory traffic, not split further.
- At the lowest level, removing shadows saved about 1.25 W of 2.9 W of graphics power; removing the city saved about 0.85 W.
- MetalFX used about 0.9 of 3.1 W at 30 fps. Plain enlarging at 75% instead of MetalFX at 67% saves about 0.6 W, a fifth, and is softer.

Long runs with the easing on:

| Version | Held 60 fps for | Then |
|---|---|---|
| MetalFX, 67% to 50% | about 2.5 minutes | 53 fps (3-minute run) |
| Plain, 75% to 50% | 5 minutes, limit starting at 4.6 | run ended |
| Plain, 75% to 50% | about 2 minutes | as low as 17 fps, then 50 to 55 (9-minute run, browser in use) |
| Stored sunlight | **all 9 minutes** | Limit never on in 58 samples; 3D settled at 58%. The Mac was quieter than in the run above |

**Stored sunlight** (`scripts/sunmap.gd`, `shaders/sunmap.glsl`, idea from `ff13-graphics-notes.md`): for every spot, the height its shade reaches, worked out by the graphics chip whenever the sun changes. Call `sunmap.update()` with a fresh roof map when buildings change. From about 420 m the live shadow layers fade out and rest; close up they run as before. Mountains right around the city shade its edge at low sun, at every zoom; the far ranges are left out because they would cover half the city (user's choice).

| View | Before | After |
|---|---|---|
| play | 9.2 ms | 7.1 ms |
| wide | 11.0 ms | 8.5 ms |
| street, residence, roofs (close up) | 9.1, 10.0, 7.8 ms | 9.6, 10.6, 8.2 ms: the mountain shade costs about 0.5 ms here |

Known limits: from afar people and palms cast no shadow. A long run held close up, with the live shadows on, has not been done. Simpler buildings sooner (`lod=0.65`) would save about 1 ms more but visibly strips the roofs, so it was not used. The game drops to 15 fps when another window is in front.

So plain enlarging uses less power but is **not shown to prevent the drop**. Only a run of 9 minutes or more counts as proof. `power.py` prints CLOCK CUT when the clock is merely below its top steps; use `gpu_why.py` to see a real limit.

The speed safety net now also shortens the detail distances. Zoomed out, resolution alone frees 12%; both together free about 25%.

**Zooming:** the largest sudden change in one step of a slow zoom fell from 0.47–0.66% of the picture to 0.09–0.25% (`bench=pops`). The folding costs 0 to 0.7 ms a frame.

**Shadows while zooming** (26 December, `bench=szoom`): sudden changes fell from up to 4.3% of the picture to 0.00% at five distances, with no missing shadows in 210 random views. Cost, old against new in turn: normal play +0.15 ms, rooftops +0.4, palace up close +0.8, street +0.9, desert view +1.2, whole city +1.3.

**Shadows while the sun moves** (28 December, `bench=glide`): the live shadows' grid turns with the sun, so straight edges crept and snapped back about 10 pixels, like saw-teeth. The grid now sits 27° aside and `shadow_blur` is 0.8 (was 0.35), which evens the steps out and showed no cost at 4K. The stored maps now blend the height the shade reaches, not the light, so an edge slides instead of showing twice. Things out of view no longer count as "nearest": one harvester off to the side used to coarsen the shadows of the whole picture.

**Zooming out fast** (28 December, `bench=rush`): the camera could be 97 km up before the land had bent into a globe, which left the screen white. It now waits for the land, and the globe has its ground from the first frame.

What things cost, in ms: shadows 2.2, edge smoothing 0.7, glow 0.2, true 4K instead of 1440p upscaled 0.2 (short run only). Graphics memory is 457 MB.

### Decided by the test

- **Mobile renderer.** Forward+ took about 20 ms for the same views, 26 to 28 with its better upscaler.
- **Never switch the shadow mode while running.** Godot draws one frame almost fully in shadow at each switch, which players see as a black flash.
- **Shadow layers end at fixed distances: 27, 81, 243, 729 m and so on** (`rings()` in `main.gd`). Zooming hands each place from one layer to the next, and both draw the same map at the handover. Ranges that follow the camera either jump (up to 4.3% of the picture at once) or crawl all the time.
- **Unused layers are parked in the air in front of the camera.** Left behind the last one, they draw the whole city again.
- **Godot's `tighter_shadow_caster_culling` stays off.** It drops whole blocks of shadow when the near limit moves. This was behind the old rule that layers must be 4 times longer than their start. `casters()` does the job instead.
- Film grain is drawn inside the surface shaders. As a full-screen layer it cost about 1 ms.
- **Never project a texture along the slope of the ground.** The direction changes at every pixel and turns the texture into noise. Rock uses the two level axes.
- **Compare speeds with `art/ab.sh`**, which runs old and new in turn. Other apps can triple frame times, so numbers from separate runs do not compare.
- **Watch power, not only frame time.** About 4.5 W of graphics power lasts minutes; 6 W is cut in about one.
- Aim to keep short-run frames **under 12 ms**, so there is room for heat and other apps.

### Not settled yet

- **Long play while hot.** One clean 9-minute run off-screen; real fullscreen play with other apps open is the test that counts. Next largest cost: the stone surface. Slow frames go to `slow_moments.log`, and long slow spells also record chip clock, heat and which apps used the chip in `gpu_users.log`, both in Godot's user folder.
- **Resolution once warm.** In every long run since the look pass, the 3D picture settles near 1080p (upscaled to 4K) after one to four minutes. The version before did the same.
- **The simulation's cost.** City mechanics, co-op and interface all have to fit in what is left.
- True 4K without upscaling has not been through a long run.
- Fullscreen on the real display has not been timed; tests draw off-screen.
- Installed Godot is 4.7.2; 4.8 is the current stable release.

## 8. Checklist for every new asset

- [ ] Inside the beige color range, or has a reason not to be
- [ ] Walls slope; nothing is a plain vertical box
- [ ] Reads as a shape at the farthest zoom
- [ ] Detail is in slots, seams and edges, not spread evenly
- [ ] Has something that shows human scale
- [ ] Sand has gathered on it
- [ ] Looks right in daylight, dust and night without extra work
- [ ] Four distance versions and a shadow version, inside the triangle limit

---

## Sources

Films
- [Patrice Vermette on Parts One and Two, Pushing Pixels](https://www.pushing-pixels.org/?p=19278)
- [Patrice Vermette on Part Three, Motion Pictures](https://www.motionpictures.org/2026/12/a-monument-to-power-dune-part-three-production-designer-patrice-vermette-on-rebuilding-arrakis/) and [designboom](https://www.designboom.com/design/oscar-winning-production-designer-patrice-vermette-dune-part-three/)
- [Part One cinematography](https://theasc.com/articles/dune-fear-is-the-mind-killer), [Part Two cinematography](https://theasc.com/articles/expanding-view-dune-part-two) and [the film-out process](https://theasc.com/article/dune-hybrid-finishing-digital-to-film-and-back/), American Cinematographer
- [Arrakeen city models, Erik Lehmann](https://eriklehmann.artstation.com/projects/Rnl3wy)
- [Part Two effects, DNEG](https://www.dneg.com/news/return-to-arrakis-for-a-closer-look-at-our-work-on-dune-part-two) and [Part One effects, befores & afters](https://beforesandafters.com/2021/11/06/the-dune-visual-effects-team-used-sandscreens-instead-of-bluescreens/)
- Frames: [Dune](https://film-grab.com/2022/06/24/dune-2021/), [Dune: Part Two](https://film-grab.com/2024/04/08/dune-part-2/)

Games and engine
- [Cities: Skylines 2 frame analysis](https://blog.paavo.me/cities-skylines-2-performance/)
- [Frostpunk 2 benchmarks, ComputerBase](https://www.computerbase.de/2024-09/frostpunk-2-benchmark-test/)
- Spice Wars art: [interview](https://worthplaying.com/article/2022/4/13/news/131491-dune-spice-wars-developer-interview-with-art-director-jeremy-vitry), [Level Infinite](https://www.levelinfinite.com/news/how-dune-spice-wars-art-evokes-beautiful-dangerous-arrakis/)
- [Godot renderer comparison](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)

Gaps: no Part Three frames were studied, and the articles gave no detail on spice color or sun height. Those choices are ours.

## 9. The live city

- **A change rebuilds one group:** buildings of one kind in one 224 m square. New ones rise out of the ground in dust, old ones sink.
- **Shade follows at once.** Only the changed patch of the roof map is sent to the graphics chip, and the stored sunlight is redone one pass per frame, at most every 0.7 s.
- **Never move one building through `MultiMesh.set_instance_transform` after setting `buffer`.** Godot reads everything back from the chip first, which cost up to 24 ms a frame. `cityview.gd` keeps its own copy.
- **The roof map holds heights above the ground, so buildings on uneven land are corrected for it** (`_seat`). Without that whole roofs went dark from far away.
- **Speed:** a town growing at 8x averaged 60 fps at 4K, slowest 1% of frames 19 ms. The stored sunlight is redone in 24 small strips, one a frame; as three big passes it made 1 frame in 100 take 28 ms.
- **From 600 m on, roofs ignore shade lower than 2.6 m** (`stone.gdshader`). The small things on them are no longer drawn there, and their leftover shade looked like dark blotches.
- **Water works follow the same rules as the rest:** scoops are leaning slabs with deep fins, cisterns are sunk under heavy ribbed lids. Water is never open to the sky.

## 10. The live desert

- **Dunes** start where the rock ends (z 630 m): a long windward side, a sharp crest, a steep lee side. The city's ground did not change.
- **Machine surfaces**: round parts are shaded smooth, and plates run on round the curve (`wrap()`), long and uneven. Short, even plates look like masonry or barrels. `zoo=1` with `art/shot.sh` puts every machine side by side for pictures.
- **Machines** (`art/machines.py`) are dark, scoured, riveted metal, much darker than any building, so a harvester reads from far away on pale sand. It walks on heavy legs. The carrier is a blunt body between four ring-shaped lifters and parks on the spice works like a lid. The works is built round the machines' real sizes: the pit holds a standing harvester, and flues and towers stand only at the two ends.
- **The ship** rises straight up out of the works, clear of the flues, before it flies off. One harvester stands in the pit; the others wait below its floor and rise when it is their turn.
- **The scout** is a seed-shaped flyer with a long tail and four stiff double blades that beat, fold back when it lands, and throw a shadow. It stands on a perch above the gate of the works. **The thumper** is a stake as tall as a house on three driven blades, with a weight that lifts slowly and drops.
- **Shadows from afar** are drawn on the sand in the machine's true outline (`outline()` in `ground.gdshader`), since live shadows stop about 400 m from the camera. Plain circles looked like holes.
- **Spice** is a faint rust-red dust in drifts, never a bright orange paint. Its veins are deep cinnamon, broken up and thin at the edges; the first version was salmon orange and looked painted. The sand shows what is really left (two small pictures of the rules' own grid), so a harvester leaves raked, pale sand behind it.
- **The worm is mostly not seen.** A travelling ridge of sand is the sign, then the sand falls away in a pit, then the ringed mouth comes straight up through it. All the moved sand is done in `ground.gdshader`, without extra models.
- **Dust is the color of the sand**, and is darkened at low sun, where it otherwise glowed.
- **Measured at 4K on the M2 Air, short runs:** city views 9.1 ms a frame, against 8.6 before spice. A worm attack is 12.3 ms at a normal distance and 15.2 ms close up. With the hand-played spice (27 December, Mac cooled down first): attack 12.1 ms at a normal distance and 14.3 to 14.7 close up, with one late frame of 35 ms in one close-up run, cause unknown. On a warm Mac the same close-up attack took 19 to 20 ms. Every pixel first looks for the nearest piece of the worm's trail once and does the rest on that piece only; checking all of them three times cost 2 ms more.
- **Not measured:** heat over a long run with the desert in view.

## 11. The three buildings of the later stages

All from cut stone like the rest, no metal, seen from far away as one shape each. Sources: `watchtower`, `shiphall` and `citadel` in `art/kit.py`.

- **Watch tower** (67 m): two leaning blades with a deep cleft between them, under a blunt head with one long eye.
- **Ship hall:** the pit and walls of the spice works, so a ship sits in it the same way, shut by one great leaning wall and open at the other end between two gate towers.
- **Citadel** (over 90 m, the tallest thing in the city): three battered tiers with tall wedge buttresses, and a tower split from foot to crown by a slot of shade.
- **Measured at 4K, short runs:** a growing town took 8.3 ms a frame with all three in it and 8.4 ms without. A worm attack 11.6 to 12.3 ms, as before.

## 12. The planet
- **Seen as an ocean:** sand seas, rock islands, pale salt flats, ice at the poles. From space the desert turns a deep ochre, with a thin lit rim of air and black space behind.
- **How it is drawn:** six baked maps (`art/planet.py`) plus two repeating tiles of dunes and crags; square tiles of ground that split as the camera nears (`planetview.gd`, `planet.gdshader`). About 61 MB of graphics memory.
- **Sun:** it keeps its place in the sky wherever you look, so the side you see is always lit. From space it stands a little aside, to show the round.
- **Cities from afar:** drawn in full up to 42 km, then as a relief of their roofs and rocks.
- **Hills throw no live shadows.** The stored sunlight already holds their shade. Turning live ones on put dark smudges on the sand at dusk and night.
- **Measured at 4K, short runs:** 7.3 to 9.6 ms a frame at every height from 300 m to 420 km. The growing town took 8.4 and 8.3 ms, against 8.2 for v0.5.1, turn about.

## 13. The Ultra setting (asked for by voice, built 29 December 2026, not yet seen by the owner)
Settings, "Graphics". Asked for: heavy ray tracing, light rays like in Red Dead Redemption 2, and city lights that never go out when you zoom out at night. The 4K 60 on an M2 rule does not apply to it. Off by default. The style is the same as in Standard: the same colors, sun, sky and models.

**How it works**
- **Standard is not touched.** Ultra's shaders are the same files with `ULTRA` defined at run time (`Ultra._more`). Nothing of it runs or takes memory until it is switched on, and switching it off gives everything back.
- **Traced light** (`rays.gd`, `rays.glsl`, `raysoft.glsl`): one ray for every four pixels finds the wall or sand, then asks three things: is the sun's disc in sight, what does one random direction see, and which window lights this spot. Earlier frames and neighbours on the same face take the noise out. It brings shadows that are sharp at the foot and soft far away, light thrown back by sunlit walls, and lamplight that is really blocked by walls. People and machines keep their live shadows.
- **Beams** (`shafts.gd`, `shafts.glsl`): the air in front of the camera is cut into 256 x 144 x 88 boxes. Each asks the stored sunlight whether it is in the shade. Lamps make the air glow at night.
- **City lights** (`lamps.gd`, `glint.gdshader`, `beacon.gdshader`): every lit window is a lamp, read from the models themselves, so new buildings need no extra work. Each is also a point of light that is never drawn smaller than about two pixels. Beyond 42 km, where the houses are no longer drawn, every city of the planet is a cluster of up to 220 lights.
- Fine shapes are drawn twice as far away, edges are smoothed with four samples, and Auto resolution starts at every pixel of the screen and never goes below two thirds.
- **Without a card that can trace light** everything but the traced light still works, and the menu says so.

**How it was tuned** (`bench=ultra` makes the pictures and times, `art/ultra_score.py` gives the numbers; one change at a time, judged by eye next to Standard)

| Round | Changed | Result |
|---|---|---|
| 0 | First picture | Beams burnt out a third of the picture when looking at the sun |
| 1 | Beams level off towards the sun, lamps up, shade in the air darker | Beams can be seen, nothing burnt out. Lamplight on the ground four times as wide |
| 2 | Wider halo, brighter window points | City lights hold at every distance. 16 to 18 ms, too slow |
| 3 | A quarter of the pixels traced instead of 44%, fine shapes at 2x instead of 3x | No visible loss, 12 to 13 ms |
| 3b | The noise filter leaves hard shadow edges alone, sun a little wider | Shadows were smeared, now crisp at the foot |
| 4 | The guessed bounce light goes where the real one was found | Walls in the shade had been washed out. Contrast is back |
| 5 | Lamps up again, a little more glow in the air | Warm streets at night. The strongest glow looked muddy from close by and was turned down by a third |

**Measured** on an RTX 2060 (6 GB) at 2560 x 1440, every pixel drawn, in ms a frame (Standard in brackets): small town 12 to 14 (3 to 5), a capital 12.6 to 18 (3 to 8). Graphics memory in the capital 1.3 GB (0.8 GB). Not measured on a Mac, and not at 4K.

**Checked:** Standard's pictures differ from those before the change by as much as two runs of the same version do. `bench=ultra check=1`, with and without `rt=0`: on and off eight times leaves nothing behind, windows seen from 460 m to 2,400 m, a still view holds still, lamps come and go with their houses, no hour is black or burnt out.
