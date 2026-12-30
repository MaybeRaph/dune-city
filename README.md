# dune-city (working title)

Dune-inspired city builder with a 4X layer, made in Godot 4.7. You start with a landing pad on bare rock, draw roads and paint districts, and the city grows by itself as long as there is water, work and room. Harvesters bring spice from the open desert to pay for it, until the worm hears them. Zoom out to the whole planet, and share it with up to three friends.

**Version 0.10.0.** Alone or with up to three friends on one planet, from a bare camp to a capital: roads and districts, water and people, spice and the worm, six milestones, a globe to zoom out to, freighters with real cargo, co-op, and a first refuge in the deep desert for whoever has built the Citadel. It can be heard, too: 84 sounds, each with its own volume group in the settings. Still to come before 1.0: music, a real name, rival houses, and balancing from play.

The look, the reasons for it and the measured frame times are in [docs/art-direction.md](docs/art-direction.md). Game rules and the co-op plan (1 to 4 players) are in [docs/game-design.md](docs/game-design.md). Where each sound plays is in [docs/sounds.md](docs/sounds.md).

## Run it

In a fresh copy from GitHub, prepare the art first. Run this line twice: Godot 4.7.2 drops two of the graphics programs on the first pass, and without them the buildings stay invisible.

    ~/Downloads/Godot.app/Contents/MacOS/Godot --headless --path game --import

Then:

    ~/Downloads/Godot.app/Contents/MacOS/Godot --path game

| Key | Does |
|---|---|
| WASD or arrows | Move |
| Q, E or right drag | Turn; drag up and down to tilt |
| Wheel or two fingers | Zoom |
| Shift + 1 2 3 4 | Hold one light: day, low sun, dust, night |
| Shift + 5 | Let the day run on |
| F | Fullscreen (needed for true 4K) |
| R V | Draw a street, an avenue |
| H I T | Paint housing, industry, trade |
| G B C | Place an air well, a great well, a cistern |
| P | Place a spice works (comes with a harvester, a ship and a scout flyer) |
| O | Scout: click a spice field to find its veins and keep watch there |
| N | Harvest: click the exact spot where a harvester should be set down. The tick beside the line keeps ships out beside their harvesters |
| K | Thumper: click the open sand to draw the worm there |
| 1 to 9 | Go to that harvester |
| Click the sand, or drag from a harvester | Steer the chosen harvester. Shift + click adds to its route |
| L | Lie still, or start again (the chosen harvester, or the hunted one) |
| U Y 0 | Place a watch tower, a ship hall, the Citadel (each opens with a later milestone). In a refuge, U plans a convoy to the city and Y places a weaving hall, K tent hall |
| M | Milestones: what the next stage takes and brings |
| Z | Call every harvester back, the hunted one first |
| J | Look at the trouble the game is warning about |
| X | Clear |
| Click a building | Who lives or works there. On a spice works: buy harvesters. Harvesters and spice fields can be clicked too |
| Space | Pause. People, machines, the worm and dust all hold still; you can keep building and planning |
| Tab | The whole planet, and back |
| Enter | Cargo: send goods to another city, or ask for them |
| Esc | Put the tool down, or open settings (new city, main menu and quit are there) |

The city saves itself every minute and when you quit. To see the finished showcase city used for look and speed tests, add `-- showcase`.

## The planet
Zoom out past the city, or press Tab. Click a city to fly there, or the freighter to follow it. To rebuild it: `JOBS=3 ./art/build.sh planet`, then `Godot --headless --audio-driver Dummy --path game --script res://tools/pack_planet.gd`. To play its test on a copy of a save: `./art/godot.sh -- bench=planet game=empty res=1600x900 save=COPY`.

## Playing together
Start menu, Play together. One player opens a world, the others join from their list (same network) or with the host's code (internet). To try it alone, `./play_two.sh` opens two windows; in the second, join with `127.0.0.1` as the code. The rules and limits are in [docs/game-design.md](docs/game-design.md).

## Builds for friends
`./art/release.sh mac` makes the Mac app, and `./art/release.sh windows PATH/TO/GODOT_WIN64.exe` the Windows folder, both zipped in `art/tmp/release`. Each holds Godot itself and the game's files, so nothing has to be installed. The builds are not signed by Apple or Microsoft, so each computer asks once before opening them. Everyone in a shared world needs the same version.

## Folders

- `game/` the Godot project. `scripts/sim.gd` is the city's rules, `stages.gd` the milestones and `milestones.gd` their panel, `refuge.gd` the rules of a refuge in the deep desert, `gatherview.gd` what lies round it and who goes out for it, `expedition.gd` the panel that founds one, `sound.gd` everything you hear, `convoy.gd` the rules of a convoy between refuge and city, `trail.gd` its panels and `convoyview.gd` the people on the way, `folk.gd` the desert people who live near a refuge, `planet.gd` the rules between cities, `realm.gd` a whole game (alone or shared), `link.gd` the network, `together.gd` and `cargo.gd` their panels, `planetview.gd` and `planetmarks.gd` draw the planet, `sands.gd` the rules of spice, harvesters and the worm, `desertview.gd` draws those, `marks.gd` the markers over the desert, `cityview.gd` draws it live, `builder.gd` is the toolbar, `main.gd` builds the scene; `shaders/arrakis.gdshaderinc` is the shared light.
- `art/` scripts that generate every model, texture and terrain in Blender. No downloaded assets.

| Script | Does |
|---|---|
| `art/build.sh [kit machines textures near far layout]` | Rebuild art. After `kit` or `machines`, run Godot once with `--headless --path game --import` |
| `python3 art/grade.py` | Rebuild the film color tables |
| `Blender -b -P art/people.py` | Rebuild people and palms, then import as above |
| `art/ab.sh OLD_GAME_DIR play,bowl` | Time an older copy against this one, in turn |
| `art/shot.sh OUT play,bowl:dust` | Save pictures at 4K |
| `art/bench.sh mobile 2 play,bowl` | Frame times. `ablate` times each feature, `soak` is the heat test, `stress` plays like a restless player |
| `art/rules.sh` | Tests the city's rules (`tests/rules.gd`) water and people (`tests/water.gd`), spice and the worm (`tests/desert.gd`) milestones and four players sharing a world (`tests/stages.gd`, `tests/coop.gd`; for the first add `-- save=copy.save` for an older city), side by side in a few seconds |
| `Godot --headless --audio-driver Dummy --path game --script res://tests/pace.gd` | How fast a patient player's town grows, day by day. Use it when changing any number |
| `Godot --headless --audio-driver Dummy --path game --script res://tests/climb.gd -- days=300 seed=7 every=20` | How long a patient player needs from camp to capital. Use it when changing `stages.gd` |
| `art/godot.sh -- bench=miles game=empty res=1600x900 rank=0 [save=copy.save]` | Plays through the milestones with real clicks and keys. `rank=0..5` sets the stage in any test |
| `art/godot.sh -- bench=glide game=empty res=1600x900 save=copy.save out=DIR [at=0.35,0.70 dist=250,900]` | Films one line of the screen while the sun moves: a smooth shadow draws a clean slant, a jerky one a staircase |
| `art/godot.sh -- bench=rush game=empty res=960x540 save=copy.save out=DIR` | Zooms out as fast as a hand can and looks for white frames |
| `SLOT=1 …` before any of these | Gives the test window its own place. A covered window draws nothing, so tests side by side need one each |
| `art/godot.sh -- bench=sky game=empty save=copy.save out=DIR see=NAME:0.7:storm260` | Pictures of any hour and weather (`calm`, `dry`, `storm` + steps since it began, `well`, `cistern`). Always on a copy of a save |
| `art/godot.sh -- bench=skyrun game=empty save=copy.save mins=8 secs=40 [wx=storm] [ab=sky]` | Frame times while the day runs, and whether the shadows keep up. `ab=` switches one thing on and off every second, so heat weighs on both alike |
| `art/godot.sh -- bench=flight game=empty save=copy.save` | Every freighter route: never a jump, never through a mountain. Run after changing the planet's land |
| `art/godot.sh -- bench=coop role=host port=27000 game=empty res=1600x900 save=copy.save out=DIR`, and the same with `role=guest` at the same time | Two whole games play together with real clicks. Add `again=1` to both to close, reopen and rejoin a world |
| `python3 art/icons.py`, `Blender -b -P art/relief.py [-- frieze\|emblem]` | Redraw the interface's glyphs, or its carvings |
| `art/godot.sh -- bench=title game=empty res=1600x900 rank=0 save=copy.save` | Works the start menu with real clicks and keys. It writes to the save it is given, so always pass a copy |
| `art/godot.sh -- bench=refuge game=empty res=1600x900 save=copy.save out=DIR land=d1` | Founds a refuge and plays it, with pictures. `land=d1..d4` chooses the place. `gather` stops after sending parties out. The rules alone are in `tests/refuge.gd` and `tests/gather.gd`, part of `art/rules.sh` |
| `art/godot.sh -- bench=convoy game=empty res=1600x900 save=copy.save out=DIR land=d1` | Sends a convoy from a refuge to the city and home again, through a worm, a storm and a find, with pictures. The rules alone are in `tests/convoy.gd` |
| `art/godot.sh -- bench=folk game=empty res=1600x900 save=copy.save out=DIR land=d1 part=visits` | The desert people: their door, a visit and its answers, dew suits, worm teeth. `part=ride` sends a convoy on the back of a worm, `part=tents` lies out a storm under the sand. With pictures. The rules alone are in `tests/folk.gd` |
| `Godot --headless --audio-driver Dummy --path game --script res://tests/friends.gd` | How fast the desert people come to trust three kinds of player. Use it when changing `folk.gd` |
| `art/godot.sh -- bench=sound game=empty res=640x360 save=copy.save part=city` | Does every sound come when it should, and go again? In silence. `part=den` is the refuge, `ride` a convoy, `start` a new city (needs a `save` that does not exist yet), and `loud` measures how loud things are and whether the worst of it would crackle |
| `art/godot.sh -- bench=ui game=1 ticks=5200` | What the interface costs at 4K |
| `art/godot.sh -- bench=play game=empty res=1280x720` | Uses the toolbar with real key and mouse events |
| `art/godot.sh -- bench=ultra check=1 game=1 ticks=9000 res=1280x720 [rt=0]` | Checks the Ultra graphics setting: switching, memory, city lights at every distance. `rt=0` plays a card that cannot trace light |
| `art/godot.sh -- bench=ultra ultra=1 game=1 ticks=9000 res=2560x1440 mode=native out=DIR [u.lamp=20] > DIR/log`, then `python3 art/ultra_score.py DIR [DIR_BEFORE]` | One round of tuning Ultra: fixed views, frame times, and numbers to compare. `u.NAME=` tries another value (`knobs` in `ultra.gd`). `game=empty save=copy.save` uses a real city |
| `ultra=1` on any test | Plays it with the Ultra setting on |
| `art/godot.sh -- bench=desert game=empty` | Plays spice and the worm the same way: scout, set down, steer, flee, get eaten |
| `art/godot.sh -- bench=walk game=empty res=1600x900 [save=copy.save]` | Checks that everyone has room to walk and that a pause stops them |
| `art/godot.sh -- bench=attack game=1 ticks=3000 people=0 [dist=150] [parts=1]` | Frame times during a worm attack; `parts=1` says what each part costs |
| `art/shot.sh OUT @0.6_0.3_330:day game=1 ticks=3000 people=0 stage=strike at=3.4` | Pictures of the desert: `stage=home`, `out`, `work`, `hunt` or `strike` |
| `Blender -b -P art/fit.py [-- shiphall]` | Tests whether a ship clips the spice works or ship hall, with the real meshes. Run after changing either |
| `art/godot.sh -- bench=berths game=1 ticks=3000 people=0 res=640x360` | Watches three ships for days: walls and ships must never touch |
| `art/godot.sh -- bench=grow game=1 ticks=5200 secs=12 dist=620` | Frame times while a town grows at 8x |
| `art/shot.sh OUT @0.35_0.6_900_0_120:day game=1 ticks=9000` | Pictures of a grown town |
| `python3 art/gpu_clock.py 5 12` | Graphics chip clock, heat level and power. Run it beside any long test |
| `art/ablate.sh "live shadows,no msaa"` | Milliseconds each part of the picture costs, and triangle counts |
| `python3 art/gpu_why.py 10 60` | Which limit macOS is applying to the chip |
| `python3 art/energy.py 10 6` | Chip watts, and processor watts per program |
| `python3 art/power.py "no shadows,no city" 5 scale=0.5` | Watts each part of the picture costs at 60 fps |
| `art/bench.sh mobile pops x res=960x540 mode=native people=0 grain=0 out=DIR` | Finds sudden changes when zooming. Run after changing any distance version |
| `art/bench.sh mobile live x res=960x540 out=DIR` | Checks every frame for one-frame flashes. Run after any lighting or camera change |
| `art/bench.sh mobile szoom x res=960x540 mode=native people=0 grain=0 out=DIR` | Shadow changes during a slow zoom; should print 0.00% |
| `art/bench.sh mobile shadows x res=960x540 mode=native rules=game` | Looks for missing shadows from random views |

Tests are silent: the scripts in `art/` start Godot with `--audio-driver Dummy`, and so should you when you start one by hand. Tests render 4K off-screen in a small window. Run timings alone, or they skew each other.
