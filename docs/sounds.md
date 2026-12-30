# Sounds

84 files in `game/assets/sounds/`, 18.5 MB, Ogg at 48 kHz, made on 30 December 2026. **Since version 0.10.0 the game plays them** (`game/scripts/sound.gd`). 32 of them loop without a seam, and their import settings already say so. The rest play once. How they were made and why they sound like this is in [sound-plan.md](sound-plan.md).

The first eight were heard and liked, and the thumper was then made heavier. **The others have not been listened to by a person yet,** only measured, so expect changes. Names stay the same when a sound changes.

## How it should feel

- **Quiet first.** The desert is nearly silent, so the worm, the storm and the machines feel huge when they come. If in doubt, play less.
- **You hear what you look at.** Close to a harvester you hear the machine, high above the city only wind and a far murmur, over the planet a low drone.
- **Weight comes from below.** The worm is felt (`worm_far`) long before it is heard. It has no voice.
- **Nothing beeps.** Menus are stone.

## How it is built in

- **Tests must stay silent.** Every test and bench command has `--audio-driver Dummy`, and so have the scripts that start them.
- **One script** (`game/scripts/sound.gd`). It finds out nearly everything by watching: `sim.sands` (`rigs`, `ships`, `flyers`, `thumpers`, `worm` with their `state`), `sands.events`, `sim.storm()`, and in a refuge `parties`, `visit` and `sands.worm`. Only three places tell it something: `main.order()` (a command and what came of it), `builder._news()` (the messages) and the buttons in `ui.gd`.
- **To add a sound:** its name, bus and loudness go into `LIST`. Something that lasts is asked for with `loop()` in every frame it should be heard. Something that happens is played once with `play()`.
- **To check them:** `bench=sound` (see the README) plays through the city, the refuge and the planet in silence and says which sound did not come.
- **It only watches.** It must never change a `Sim` or use its `chance`: cities have to come out the same on every computer. Use `randf()` for variety, as `desertview.gd` does.
- **Four buses** below Master: surroundings, effects, menus, music (still empty). In the settings one slider each and one for everything, from 0% to 100% in steps of 10. Music gets its own once there is some. A limiter on Master keeps a storm, a worm and a horn together from crackling.
- **Things with a place** use `AudioStreamPlayer3D`. The camera is 100 to 1,700 m away, so the usual distances are far too short: machines are at full strength within 120 m and gone at 2,500, buildings and people much sooner. `near()` works that out, and the engine only decides the side it comes from.
- **A pool of 24 players.** The nearest and loudest win. No more than three of the same loop at once: a city with nine harvesters needs three to sound like nine.
- **Fade everything that loops,** in and out, over 0.5 to 2 s. Start each loop at a random place, so that two harvesters never run in step.
- **A little variety** for what plays once: pitch 0.95 to 1.05, loudness up to 2 dB. Not for `danger`, `milestone`, `trust`, `note` and `friend`.
- **Pause** stops the machines and people (fade 0.3 s). Wind and menus go on. At speed 2 and 3 play loops at their usual pace, never faster.
- **When the worm strikes, make room:** the surroundings go down by 8 dB and come back over 6 s. At higher speeds the sound starts further in, so that the blow still falls as the body breaks through.
- **Together with others** everyone hears only what is on their own screen.

What came out differently from the tables below:

- `lander` plays once, when a new city begins. On screen the landers only ever stand on their pad.
- `wind_open`, `wind_night`, `camp`, `crowd` and `city_night` play 3 to 10 dB below "Start at", and `market`, `industry` and the wells fade sooner: at full strength they were as loud as a worm striking.
- `note` plays only for a message that has no sound of its own, and never for the tips that stay on screen.
- `convoy` and `worm_ride` can also be heard on the planet, close to a convoy.

## Which sound where

Names and lines are those of `deep-desert-stage-4`. "Start at" is the loudness in dB, as it stands in `LIST`; the files are already roughly balanced against each other.

### The air

| File | What | Plays | Seconds | Start at |
|---|---|---|---|---|
| `wind_open` | Desert wind | Always over the desert, by day. Louder with `wind_now` in `main.gd` | 29, loop | +2 |
| `wind_night` | Night wind | Crossfade with `wind_open` by the time of day | 26, loop | +3 |
| `wind_rock` | Wind in the rocks | Camera close to a cliff or a tall building | 20, loop | 0 |
| `sand_hiss` | Running sand | Camera low over open sand | 15, loop | 0 |
| `dry_wind` | Dry winds | `sim.dry()` | 20, loop | 0 |
| `planet` | The planet | Replaces everything else as `dist` goes from the city out to the globe | 30, loop | 0 |
| `storm_far` | Storm far away | The day before `sim.storm_at` (message key `front`), rising. `main.gd` already works out where the front is | 24, loop | 0 |
| `storm_arrive` | Storm arrives | Once, when the front reaches the city | 9 | -1 |
| `storm_in` | Inside the storm | `sim.storm()`, fading in under `storm_arrive` | 26, loop | -2 |
| `storm_end` | Storm passes | Once, when `sim.storm()` turns false. Fade `storm_in` out over 2 s | 9 | 0 |

### The city

| File | What | Plays | Seconds | Start at |
|---|---|---|---|---|
| `camp` | Camp | Camp and small towns, close up. Fade into `crowd` with `sim.people` | 22, loop | 0 |
| `crowd` | Great city | Over a large city by day. Loudness by the number of people in view | 26, loop | -2 |
| `market` | Market | Trade districts, close up | 22, loop | 0 |
| `city_night` | City at night | Over the city at night, instead of `crowd` | 24, loop | 0 |
| `industry` | Industry district | Industry districts, close up | 20, loop | 0 |
| `ship_hall` | Ship hall | Spice works and ship halls, close up | 24, loop | 0 |
| `wells` | Air wells | Air wells and great wells, close up | 21, loop | 0 |
| `citadel` | Citadel | The Citadel, close up | 28, loop | 0 |
| `tower_call` | Watch tower | `sands` event `spotters` | 5 | -6 |
| `road` | Laying a road | A street or avenue is laid (`sim._road` returned 1) | 2 | -10 |
| `zone` | Painting a district | A district is painted. At most four a second | 1 | -14 |
| `place` | Placing a building | A single building is placed | 3 | -8 |
| `rise` | A building rises | A building grows, only close to the camera. At most two at once | 6 | -10 |
| `clear` | Clearing a building | Something is cleared, or an empty building sinks | 5 | -8 |
| `refuse` | Can't build here | A command returned 0 | 1 | -10 |

### Spice and machines

| File | What | Plays | Seconds | Start at |
|---|---|---|---|---|
| `harvester` | Harvester at work | Harvester in state `WORK` and not `still` | 16, loop | -3 |
| `harvester_step` | Harvester takes a step | Close up while it is steered | 4 | -10 |
| `harvester_start` | Engines on | `still` turns false, or it is set down | 6 | -6 |
| `harvester_stop` | Lie still: engines off | `still` turns true | 6 | -6 |
| `carrier` | Carrier ship hovering | Ship in state `AIR`, and while it stays beside a harvester | 18, loop | -4 |
| `carrier_rise` | Ship lifts off | Ship goes to `RISE` | 8 | -6 |
| `carrier_land` | Ship lands | Ship goes to `LANDING` (touches down at 4.6 s) | 8 | -6 |
| `hook` | Clamps take the harvester | Ship goes to `HOOK` | 5 | -6 |
| `pull_free` | Pulled out of the sand | The harvester leaves the sand, only when more than half full (it comes free at 3.1 s) | 6 | -6 |
| `scout` | Scout flying | Flyer in `GOING`, `LOOKING`, `WATCH`, `BACK` | 12, loop | -3 |
| `scout_fold` | Scout lands, wings fold | Flyer goes back to `IN` | 3 | 0 |
| `thumper_set` | Setting a thumper | The flyer sets a thumper down | 4 | 0 |
| `thumper` | Thumper | Each blow. On screen it falls every 9 steps, 0.9 s, where `desertview._thumper` throws up dust (`u.beat` changes) | 2 | -3 |
| `spice_found` | Spice found | `sands` event `seen`, and new spice coming up (`blow`) | 6 | 0 |
| `spice_in` | Spice delivered | A harvester is emptied at the works | 6 | 0 |
| `freighter` | Freighter between cities | Freighter in `cargo.gd`, close to the camera | 26, loop | -4 |
| `lander` | Lander bringing people | Landers in `cityview.gd` (touches down at 3.4 s, ramp at 6.4 s) | 8 | -10 |

### The worm

| File | What | Plays | Seconds | Start at |
|---|---|---|---|---|
| `worm_far` | First tremble | `worm.state == "hunt"`, camera far from it. Rises as it comes closer | 20, loop | 0 |
| `sand_tremble` | Sand starts to dance | Once, when the worm first turns to something of the player's | 4 | 0 |
| `worm_near` | Worm coming | `hunt`, at the worm's place, from about 400 m to its prey | 18, loop | -2 |
| `worm_collapse` | The ground lets go | The pit of a smaller strike: a thumper taken, a building of a refuge | 7 | -3 |
| `worm_strike` | Worm strikes | Start at step 0 of `strike`. The blow is 2.15 s in, just as the body breaks through (step 19 to 44) | 12 | +3 |
| `worm_sink` | It goes down again | End of `strike`, and `leave` | 9 | -3 |
| `worm_call` | A dune hums far away | Deep desert, far away, every few minutes at most. Also `turned` | 9 | -14 |
| `mount` | Climbing onto the worm | Refuge: riders climb up (`w.state = "ride"`) | 7 | -5 |
| `worm_ride` | Riding the worm | While the ridden worm is on screen | 20, loop | -3 |

### Deep desert

| File | What | Plays | Seconds | Start at |
|---|---|---|---|---|
| `refuge_air` | Air of the refuge | Refuge, always. Instead of `wind_open` close to the rock | 26, loop | 0 |
| `hearth` | Hearth | At the hearth | 24, loop | +2 |
| `craft` | Craft hall | Craft hall at work | 22, loop | 0 |
| `weave` | Weaving hall | Weaving hall at work | 19, loop | -5 |
| `dew` | Water in the cistern | Dew snares, cisterns, still house | 18, loop | -6 |
| `walk_party` | People crossing the sand | A party or convoy on the way, close up | 18, loop | 0 |
| `walk_soft` | Stepping softly | A party that steps softly | 16, loop | 0 |
| `hush` | Lie still | Lie still (L) is switched on in a refuge. Fade the halls out over 1 s | 5 | 0 |
| `wreck` | Working at a wreck | A party works at a find of kind `wreck` | 6 | 0 |
| `refuge_place` | Placing a tent | A piece is placed in a refuge | 2 | 0 |
| `convoy` | Convoy with sledges | Sledges on screen. Together with `walk_party` | 18, loop | 0 |
| `dig_in` | Digging in | Parties dig in (`storm_at - DIGS`), and a convoy that answers `dig` | 5 | 0 |
| `tent_air` | In a sand tent | Camera close to buried tents during a storm | 22, loop | 0 |
| `folk_come` | The desert people arrive | The desert people stop in front of the first buildings and the card opens (`cry` with `asks`) | 6 | 0 |
| `folk_door` | The door in the cliff | The player goes to their door, or a party arrives there | 6 | 0 |
| `trust` | Trust won | Trust goes up a step (`folk.gd`, `LEVELS`) | 8 | 0 |
| `wronged` | Trust broken | Trust falls below a step, a promise is broken, water is gone in the night | 6 | 0 |
| `teeth` | A worm's tooth | A party comes back with teeth | 3 | 0 |
| `lost` | People lost | People die: storm, worm, convoy. Never more than once every few seconds | 7 | -6 |

### Menus and messages

| File | What | Plays | Seconds | Start at |
|---|---|---|---|---|
| `hover` | Pointing at a button | Pointer enters a button (`ui._button`, `ui._dress`) | under 1 | 0 |
| `click` | Pressing a button | A button is pressed. Pick one of `click`, `click2`, `click3` at random | under 1 | 0 |
| `open` | A panel opens | Settings, milestones or a card opens | 1 | 0 |
| `close` | A panel closes | And closes | 1 | 0 |
| `tool` | Choosing a tool | A tool is chosen in the builder bar | 1 | 0 |
| `pause` | Pause and speed | Speed changes, or pause | 1 | 0 |
| `note` | A message | A message of level 0 | 3 | -6 |
| `friend` | A friend joins | A friend joins | 4 | -4 |
| `milestone` | New milestone | `milestones.open("reached")` | 11 | -4 |
| `warn` | A warning | A message of level 1 | 4 | -8 |
| `danger` | Danger horn | A message of level 2, once for each danger | 8 | -6 |
| `cargo` | Cargo sent | Cargo or a convoy is sent | 2 | -10 |

## Changing a sound

- `art/sounds/build.sh [name or group]` builds them from the recordings, checks them and makes `art/sounds/listen.html`, a page with every sound on it. Groups are the files `first`, `air`, `machines`, `stone`, `worm`, `life` and `people`. It uses Blender's own Python and a Mac's `afconvert` for the page.
- Then `blender -b --factory-startup -P art/sounds/pack.py` writes the Ogg files, and Godot needs `--import` once.
- The 39 recordings (285 MB) are not in the repository. All are from BigSoundBank and CC0, and `sound-plan.md` links to each. A person has to download them, because the owner asks AI tools not to fetch the audio. They go into `art/sounds/raw/`, named by their number, such as `0580.wav`.
- **Rights:** CC0 allows any use, also in a public repository and in a game that is sold. No credit is needed, but a line in the credits would be kind.
