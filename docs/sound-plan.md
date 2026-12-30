# Sound plan

Written 29 December 2026 for version 0.9.0. **We took the free way** (see the end): all 82 sounds are built from 39 free recordings with `art/sounds/build.sh`, and nothing was generated. Since version 0.10.0 the game plays them. The prices below are ElevenLabs' own estimates: 20 credits a second for sound effects, 15 a second for music.

## The sound of the game

- **Real, dry, close to nature.** Sand, stone, cloth, metal, breath. Nothing that sounds like a synthesizer or a space game. The films' sound team worked almost entirely from real recordings, and so should this.
- **Quiet first.** The desert is nearly silent, so the worm, the storm and the machines feel huge when they come.
- **Weight comes from below.** Big things are slow and low. The worm is felt as a trembling in the sand long before it is heard. **It has no voice:** only sand, weight and suction.
- **You hear what you look at.** Close to a harvester you hear the machine, high above the city only wind and a far murmur, over the planet a low drone.
- **Menus are carved stone,** so they sound like small stones and dark metal. No beeps.
- **Original.** Nothing copies a sound, a voice or music from the films, and no film names go into the prompts.
- **No spoken lines.** Crowds are murmurs without words.

## The air of the place (7 sounds, 4,880 credits)

| Sound | Where it plays | Seconds | Takes | Credits | Prompt |
|---|---|---|---|---|---|
| `wind_open` | Open desert by day | 20 (loop) | 2 | 800 | Steady dry desert wind over open dunes, low and wide, fine sand hissing faintly, no gusts, no birds |
| `wind_night` | Desert and city at night | 20 (loop) | 2 | 800 | Very quiet cold night wind over sand, low breath, almost silent, wide empty space |
| `wind_rock` | Cliffs, tops of tall buildings | 15 (loop) | 2 | 600 | Wind moaning through a narrow rock cleft, deep hollow tone, dry stone |
| `sand_hiss` | Close to the ground | 12 (loop) | 2 | 480 | Fine dry sand grains sliding over a dune crest, soft continuous hiss, close-mic |
| `dry_wind` | Dry winds | 15 (loop) | 2 | 600 | Hot hard dry wind, sand streaming fast over stone, rasping, tense |
| `planet` | Zoomed out to the planet | 20 (loop) | 2 | 800 | Deep low rumbling drone, very slow swell, vast and airless, felt more than heard |
| `refuge_air` | Deep desert refuge | 20 (loop) | 2 | 800 | Quiet inside a sheltered rock hollow, distant wind far above, heavy cloth moving, rare water drip |

## The city (8 sounds, 4,760 credits)

| Sound | Where it plays | Seconds | Takes | Credits | Prompt |
|---|---|---|---|---|---|
| `camp` | Tents and stalls | 15 (loop) | 2 | 600 | Small desert camp heard from above, few low voices with no clear words, canvas flapping softly, wooden poles creaking |
| `crowd` | Homes in a large city | 20 (loop) | 2 | 800 | Large stone city heard from high above, distant murmur of thousands of people, no clear words, soft reverberation between stone walls |
| `market` | Trade districts | 15 (loop) | 2 | 600 | Covered stone market, low murmuring crowd, no clear words, clay and metal wares handled, warm echo |
| `industry` | Industry districts | 15 (loop) | 2 | 600 | Heavy machinery working inside thick stone walls, slow deep pulse, muffled metal, low hum |
| `city_night` | The city at night | 15 (loop) | 2 | 600 | Sleeping stone city at night, far low hum, one distant footstep echo, very quiet |
| `ship_hall` | Spice works and ship halls | 12 (loop) | 2 | 480 | Vast stone hangar, low ventilation breath, distant heavy metal creak, long echo |
| `wells` | Air wells and great wells | 12 (loop) | 2 | 480 | Large stone wind scoop drawing air, slow hollow breathing tone, faint trickle of water deep inside |
| `citadel` | The Citadel | 15 (loop) | 2 | 600 | Enormous empty stone hall, very low resonant hum, air moving slowly, solemn |

## Building (7 sounds, 692 credits)

| Sound | Where it plays | Seconds | Takes | Credits | Prompt |
|---|---|---|---|---|---|
| `road` | Laying a road | 1.5 | 2 | 60 | Heavy stone slabs dragged and settled on sand, dry grinding, short |
| `zone` | Painting a district | 1 | 2 | 40 | Hand sweeping dry sand off a stone table, soft, short |
| `place` | Placing a building | 2 | 3 | 120 | Massive stone block set down on rock, deep dry thud, dust settling |
| `rise` | A building rises | 4 | 3 | 240 | Huge stone wall grinding slowly upward out of sand, deep rumble, sand pouring off, stops with a dull thud |
| `clear` | Clearing, empty buildings sinking | 3 | 2 | 120 | Stone building collapsing into sand, muffled crumble, long pour of sand |
| `refuge_place` | Placing pieces in a refuge | 2 | 2 | 80 | Heavy cloth pulled tight and wooden stake driven into sand, close and quiet |
| `refuse` | Something can't be built | 0.8 | 2 | 32 | Dull knock on solid rock, dead, short |

## Spice and machines (17 sounds, 4,040 credits)

| Sound | Where it plays | Seconds | Takes | Credits | Prompt |
|---|---|---|---|---|---|
| `harvester` | Harvester at work | 12 (loop) | 3 | 720 | Colossal harvesting machine chewing through sand, slow heavy churning pulse, deep engine, grinding metal |
| `harvester_step` | Harvester walking | 2 | 2 | 80 | Gigantic metal foot pressing into deep sand, hydraulic groan, heavy low thump |
| `harvester_stop` | Lie still: engines off | 3 | 2 | 120 | Huge engine winding down into silence, metal ticking and settling |
| `harvester_start` | Engines on | 3 | 2 | 120 | Huge engine waking, low electric swell rising into a heavy pulse |
| `carrier` | The carrier ship flying | 10 (loop) | 3 | 600 | Massive slow aircraft hovering, deep throbbing lifters, air pressure pulsing, no propeller buzz |
| `carrier_rise` | Ship lifting off | 5 | 2 | 200 | Massive ship lifting off, deep rising throb, sand blasted outward |
| `carrier_land` | Ship landing | 5 | 2 | 200 | Massive ship settling onto stone, throb sinking, heavy thud, air released |
| `hook` | Clamps take the harvester | 3 | 3 | 180 | Giant metal clamps locking on, two heavy clanks, steel cable taking strain, groan |
| `pull_free` | A full harvester pulled out of the sand | 4 | 2 | 160 | Huge machine dragged free of deep sand, suction, long pour of sand, straining metal |
| `scout` | Scout flyer | 8 (loop) | 3 | 480 | Insect-like aircraft with fast beating stiff wings, dry fluttering buzz, leathery, low purr beneath |
| `scout_fold` | Scout takes off and lands | 2 | 2 | 80 | Stiff wings slowing from a flutter to single beats and folding, dry leathery snap |
| `thumper` | Thumper beat | 3 | 3 | 180 | Heavy weight dropped on a stake driven deep in sand, one dull thump, ground resonance |
| `thumper_set` | Setting a thumper | 2 | 2 | 80 | Metal stake driven into sand, spring wound up, ratchet clicks |
| `spice_in` | Spice delivered | 3 | 2 | 120 | Fine dry powder pouring into a deep stone vessel, soft glittering rustle |
| `spice_found` | A vein is found | 3 | 2 | 120 | Fine dry powder whispering across sand, faint shimmering breath, mysterious |
| `freighter` | Freighter between cities | 10 (loop) | 2 | 400 | Enormous distant freighter passing overhead, very low slow drone, immense size |
| `lander` | Landers bringing people | 5 | 2 | 200 | Heavy landing craft touching down on stone pad, thrust fading, ramp lowering with a thud |

## The worm (7 sounds, 2,760 credits)

| Sound | Where it plays | Seconds | Takes | Credits | Prompt |
|---|---|---|---|---|---|
| `worm_far` | First tremble in the sand | 10 (loop) | 3 | 600 | Far away underground rumble, deep trembling vibration moving through sand, barely audible, ominous |
| `worm_near` | The moving ridge | 12 (loop) | 3 | 720 | Something gigantic rushing beneath the sand, roaring low vibration, tons of sand sliding, growing pressure |
| `worm_collapse` | The sand falls away | 5 | 3 | 300 | Ground collapsing into a huge pit, sand draining downward, deep hollow suction |
| `worm_strike` | The mouth comes up | 6 | 4 | 480 | Gigantic mass bursting up through sand, tons of sand thrown and falling, enormous dry suction, crushing metal, no animal voice |
| `worm_sink` | It goes down again | 6 | 2 | 240 | Immense body sliding back beneath the sand, long low grinding, sand settling into silence |
| `worm_call` | Heard far off in the deep desert | 5 | 3 | 300 | Very low groan of a huge slab of sand sliding down a dune, ground resonating, far away, no animal voice |
| `sand_tremble` | Warning | 3 | 2 | 120 | Loose sand dancing on a drum skin, rapid fine trembling, close-mic |

## Storms (4 sounds, 2,280 credits)

| Sound | Where it plays | Seconds | Takes | Credits | Prompt |
|---|---|---|---|---|---|
| `storm_far` | The wall approaching | 15 (loop) | 2 | 600 | Enormous sandstorm far away, continuous deep roar, slowly turning, ominous |
| `storm_in` | Inside the storm | 20 (loop) | 3 | 1,200 | Inside a violent sandstorm, howling wind, sand blasting against stone, deep pressure, relentless |
| `storm_arrive` | The wall reaches the city | 6 | 2 | 240 | Wall of wind and sand slamming into stone buildings, huge rising roar |
| `storm_end` | It passes | 6 | 2 | 240 | Violent wind dying away into stillness, last sand falling on stone |

## Deep desert life (8 sounds, 2,060 credits)

| Sound | Where it plays | Seconds | Takes | Credits | Prompt |
|---|---|---|---|---|---|
| `hearth` | The hearth | 10 (loop) | 2 | 400 | Small ember fire in a stone bowl, soft low crackle, close, intimate |
| `craft` | Craft hall | 12 (loop) | 2 | 480 | Few people working with hand tools on metal and stone in a cave, irregular quiet taps, scraping |
| `dew` | Dew snares, cisterns | 6 (loop) | 2 | 240 | Single water drops falling in a deep stone cistern, long echo, slow |
| `walk_party` | Parties crossing the sand | 6 (loop) | 2 | 240 | Several people walking in soft deep sand, slow, irregular shuffling steps, cloth |
| `walk_soft` | Stepping softly | 5 (loop) | 2 | 200 | One person sliding feet across sand in a broken uneven rhythm, long pauses, very quiet |
| `wreck` | Working at a wreck | 5 | 2 | 200 | Prying old metal plates off a wreck, creak and scrape, wind |
| `hush` | Lie still | 3 | 3 | 180 | Sharp breath in, then everything going silent, cloth settling |
| `lost` | People lost | 3 | 2 | 120 | Sudden muffled fall of sand, then silence, single low tone |

## Menus and messages (12 sounds, 1,214 credits)

| Sound | Where it plays | Seconds | Takes | Credits | Prompt |
|---|---|---|---|---|---|
| `hover` | Pointing at a button | 0.5 | 2 | 20 | Fingertip brushing dry stone, tiny, close |
| `click` | Pressing a button | 0.5 | 3 | 30 | Small heavy stone tile pressed into place, dry soft click |
| `open` | A panel opens | 1 | 2 | 40 | Stone slab sliding open, short, smooth, low |
| `close` | A panel closes | 1 | 2 | 40 | Stone slab sliding shut, short, soft thud |
| `tool` | Choosing a tool | 0.6 | 2 | 24 | Small metal instrument set on stone, muted click |
| `pause` | Pause and speed | 1 | 2 | 40 | Low mechanism stopping, single muted stone tick |
| `note` | A message | 2 | 2 | 80 | Single soft struck metal bowl, dark, dry, short ring |
| `warn` | A warning | 3 | 3 | 180 | Two low beats on a huge skin drum in a stone hall, tense |
| `danger` | Worm or disaster | 4 | 3 | 240 | Deep war horn from far across a desert, one long low note, rough, threatening |
| `milestone` | A new stage reached | 6 | 3 | 360 | Massive drum hit in a vast hall followed by a deep choir-like swell, solemn, no melody |
| `friend` | A friend joins or sends goods | 2 | 2 | 80 | Two soft low chimes of dark metal, warm, short |
| `cargo` | Cargo sent | 2 | 2 | 80 | Heavy container latch closing, stone and metal, short |

## Music, optional (6 pieces, 9,675 credits for one take each)

Slow and sparse: low drones, a far wordless voice, skin drums, long silences. It should come and go, never play all the time. Prompts are written once the sounds are liked.

| Piece | Where it plays | Seconds | Credits |
|---|---|---|---|
| `music_title` | Start menu | 90 | 1,350 |
| `music_day` | The city by day | 150 | 2,250 |
| `music_night` | The city at night | 120 | 1,800 |
| `music_deep` | The deep desert | 150 | 2,250 |
| `music_danger` | Worm and storm | 75 | 1,125 |
| `music_capital` | Reaching Capital | 60 | 900 |

## Total

- Sounds: **22,686** credits, and about **26,100** with 15% kept back for redoing ones that miss.
- Music: **9,675** more.
- Several versions of footsteps, thumps and clicks are made on the Mac from the chosen takes (pitch, length, echo), which costs nothing.

## First eight, to judge the direction

`wind_open`, `harvester`, `scout`, `thumper`, `worm_near`, `worm_strike`, `danger`, `click`: 3,650 credits, part of the total above.

## Rights (ElevenLabs' terms, read 29 December 2026)

- The free plan has no commercial license, and published work must carry "elevenlabs.io" in its title. Paid plans have the license and need no such credit in the title.
- Sound effects may be part of a game, but may not be made available as separate audio files or as a collection. **They must not go into a public repository as plain files.**
- Music on self-serve paid plans is allowed in an "Indie Game" (under $500,000 earned by the game, and under $1,000,000 a year from all games).

## Putting it in the game

- `project.godot` turned sound off until version 0.10.0. It is on in the game now and stays off in tests (`--audio-driver Dummy`).
- One new script that listens to what the game already reports (messages, machine states, storm, camera height), with as few changes as possible to files others are working on.
- Settings: overall, surroundings, effects, menus, music.
- Stages three and four of the deep desert (still on their own branches) bring 12 more sounds, listed below.

## The free way, compared (29 December 2026)

| | Free recordings, shaped by us | ElevenLabs |
|---|---|---|
| Cost | Nothing | About 26,100 credits (a $6 month) |
| Like the films | Very close: their team also slowed down, layered and filtered real recordings | Depends on what comes back |
| Control | Every layer can be changed after a comment | A new try each time, and it costs credits |
| Public repository | Allowed with CC0 sounds | Not allowed as plain files |
| Work | Much more: find, cut, layer, tune | Little |
| Weak spot | Very few free recordings of sand | May sound generic, and samey |

**How far it gets us** (judged from descriptions, nothing listened to yet): 36 of the 70 sounds need one recording and light work, 26 have to be built from layers, and 8 want real sand, which we would best record ourselves: `sand_hiss`, `spice_in`, `spice_found`, `worm_collapse`, `worm_sink`, `sand_tremble`, `walk_party`, `walk_soft`.

**How the films did it** (from interviews with the sound teams): the worm of the second film has no voice at all, because nothing hunts it. Microphones were buried in sand, heavy things dragged over them, and the recordings slowed down. The flyer is a beetle's wings, a purring cat and a strap humming in a storm. Machines are real machines, pitched. Four or five good winds, not fifty. In the desert air of the second film no animal from Earth can be recognised.

**Libraries and their rules**

- **BigSoundBank** (3,500+ recordings): CC0, any use, may sit in a public repository. Its owner asks AI tools not to fetch the audio, so a person downloads it: single files from their pages, or many at once as a zip with a free account and the favorites. A donation is welcome, not needed.
- **Freesound:** each sound has its own license. Take only Creative Commons 0. Needs a free account, and automated tools are not wanted. Good finds: 457159 (18 minutes of wind and moving sand in the desert of Fuerteventura), 146914 (strong wind, Atacama), 424169 (stone slab dragged over a sandy floor), 244591 (steps in sand).
- **US National Park Service:** public domain, credit asked for. Avalanche, rockfall, thunder, alligator.
- **NASA:** wind on Mars, generally free of copyright, credit asked for.
- **Sonniss** (200 GB, very good) and **Pixabay:** fine in a game, but not as plain files in a public repository.

**First eight from free recordings.** These 17 files are enough for a first version of the same eight sounds as above:

| Recording | For |
|---|---|
| [Whistling of the Wind 1](https://bigsoundbank.com/s0147.html) | desert wind |
| [Whistling of the Wind 2](https://bigsoundbank.com/s0155.html) | desert wind |
| [Wind from inside 1](https://bigsoundbank.com/s1714.html) | desert wind, worm |
| [Excavator, use](https://bigsoundbank.com/s2148.html) | harvester |
| [Wheelbarrow of limestone, filling](https://bigsoundbank.com/s1635.html) | harvester, worm |
| [Heidelberg printing press 1](https://bigsoundbank.com/s3404.html) | the harvester's slow beat |
| [Wind turbine, contact 1](https://bigsoundbank.com/s3224.html) | harvester, low hum |
| [Flying Melolonthinae (a beetle)](https://bigsoundbank.com/s1833.html) | scout |
| [Cat Purr](https://bigsoundbank.com/s0436.html) | scout |
| [Flag in the Wind 2](https://bigsoundbank.com/s1633.html) | scout's wings |
| [Bass Tom 1](https://bigsoundbank.com/s2338.html) | thumper |
| [Shot of shovel](https://bigsoundbank.com/s1084.html) | thumper |
| [Tombstone: Opening](https://bigsoundbank.com/s0580.html) | worm under the sand |
| [Thunder 8](https://bigsoundbank.com/s3181.html) | worm, weight |
| [Fall of Stone](https://bigsoundbank.com/s1022.html) | worm strike, menu click |
| [Stomach gurgling 4](https://bigsoundbank.com/s3177.html) | worm, suction |
| [Ocean Liner Horn 1](https://bigsoundbank.com/s0261.html) | danger horn |

**Our own sand:** ten minutes with a phone would cover the gap. Pour dry sand on paper, drag something heavy through it, press a fist into it, and lay the phone in a thin bag under the sand while dragging a brick over it. Salt or sugar works too.

**Tools:** Blender's own Python can cut, slow down, layer, filter and echo sounds, so nothing needs installing. **A limit:** Claude can measure loudness, length and pitch but cannot hear, so a person has to judge every sound, whichever way it was made.

## Stages three and four of the deep desert (added 30 December 2026)

| Sound | Where it plays | State |
|---|---|---|
| `convoy` | People hauling sledges | built |
| `dig_in` | Digging in before a storm | built |
| `tent_air` | Lying in a sand tent | built |
| `folk_door` | The door in the cliff | built |
| `teeth` | A worm's tooth is found | built |
| `worm_ride` | A convoy on the back of a worm | built |
| `tower_call` | The watch tower calls the harvesters in | built |
| `folk_come` | The desert people arrive | built |
| `trust` | Trust rises a step | built |
| `wronged` | A promise broken, water gone in the night | built |
| `weave` | Weaving hall | built |
| `mount` | Climbing onto the worm | built |

## The second set of recordings (22, all CC0, checked 30 December 2026)

| Recording | For |
|---|---|
| [Crowd of 50 60 people 1](https://bigsoundbank.com/crowd-of-50-60-people-1-s3515.html) | camp, crowd, city at night, market |
| [Covered market 1](https://bigsoundbank.com/covered-market-1-s3346.html) | market |
| [Fireplace 2](https://bigsoundbank.com/fireplace-2-s0031.html) | hearth |
| [Drops of water 1](https://bigsoundbank.com/drops-of-water-1-s1384.html) | dew snares, cisterns, refuge air, wells |
| [Footstep in the snow 2](https://bigsoundbank.com/footstep-in-the-snow-2-s2890.html) | walking on sand (snow presses down much like it) |
| [Anvil 1](https://bigsoundbank.com/anvil-1-s3589.html) | craft hall, industry |
| [Tibetan bowl singing](https://bigsoundbank.com/tibetan-bowl-singing-s1109.html) | trust, planet |
| [Tibetan bowl struck](https://bigsoundbank.com/tibetan-bowl-struck-s1110.html) | message, friend joins |
| [Gong very strong](https://bigsoundbank.com/gong-very-strong-s1485.html) | milestone |
| [Overtone singing d](https://bigsoundbank.com/overtone-singing-d-s3034.html) | milestone, the desert people |
| [Large ratchet](https://bigsoundbank.com/large-ratchet-s0795.html) | setting a thumper |
| [Manual chain hoist mounted](https://bigsoundbank.com/manual-chain-hoist-mounted-s1133.html) | clamps, hooks for the worm |
| [Heavy chain](https://bigsoundbank.com/heavy-chain-s0359.html) | clamps, wreck |
| [Creaking metallic door](https://bigsoundbank.com/creaking-metallic-door-s0616.html) | wreck |
| [Big rope](https://bigsoundbank.com/big-rope-s3426.html) | camp, climbing the worm |
| [Synthetic coat rubbed](https://bigsoundbank.com/synthetic-coat-rubbed-s1104.html) | cloth, weaving |
| [Air leak](https://bigsoundbank.com/air-leak-s1486.html) | ship lands |
| [Big diesel engine](https://bigsoundbank.com/big-diesel-engine-s0967.html) | engines on and off |
| [Technical room of an industry](https://bigsoundbank.com/technical-room-of-an-industry-s0504.html) | industry |
| [Man breathing](https://bigsoundbank.com/man-breathing-s2195.html) | lie still, sand tent |
| [Heidelberg printing press 2](https://bigsoundbank.com/heidelberg-printing-press-2-s3405.html) | weaving hall |
| [Wheelbarrow of limestone reversed](https://bigsoundbank.com/wheelbarrow-of-limestone-reversed-s1634.html) | sand pouring |
