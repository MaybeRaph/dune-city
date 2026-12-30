# Game design notes

Read this before building any game mechanics.

## Decided by the user

- Dune-inspired city builder with Cities: Skylines 2-style mechanics, plus a 4X layer.
- **Co-op for 1 to 4 players** (26 December 2026). "Probably", so the upper number may change. Playing alone must work too.

- **The order of work** (agreed 27 December 2026), each step playable: 1 bare rock and a camp, 2 roads and districts, 3 water and people, 4 spice and the worm, 5 co-op, 6 planet map. All six have a first version.
- **All architecture follows the Dune films**, including small things like tents and stores: sloped heavy walls, blunt single masses, deep slots, little ornament.

- **Two graphics settings** (asked for by voice, 29 December 2026): Standard, the default, made for a small laptop, and Ultra for strong graphics cards, with traced light, beams in the dust and city lights that can be seen from any distance, even from space. It changes only the picture, so players with different settings can share a world. See `docs/art-direction.md`, section 13.

## How the city grows (built)

- The land is a grid of 4 m cells. Buildings need fairly level rock; cliffs and open desert are refused.
- Only roads joined to the landing pad count. Buildings appear on zoned land within 48 m of one, roadside first.
- Stages: tents and stalls, then small stone houses, then larger blocks. A building moves up when it has stood a while and its surroundings are built up. A cap on how many neighbors may be larger keeps quarters low (`MOST` in `sim.gd`).
- Buildings only appear when the city wants them (see below).

## Water and people (built)

All numbers are constants at the top of `game/scripts/sim.gd`. One day is one minute at normal speed.

- **People** arrive with the landers when there is a free home, water to spare and work. Half of the people work. The camp starts with 16.
- **Water** is shared by the whole city and follows the roads. A person uses 1 a day, a filled industry job 0.5, a trade job 0.25. The landers bring 40 a day, enough for about 30 people.
- **Air wells** (120 a day) and **great wells** (1,000 a day, 40 workers, from the Settlement stage on) catch water from the air. Buildings within 40 m take some of their wind, other water works twice as much, so a well wants open ground and the city wants the same land.
- **Newcomers stop at 90% of the usual supply.** The rest fills the store. Without this the cisterns never filled.
- **Dry winds** come every 6 to 10 days for 1 to 2 days and cut the wells to 40%. The game warns a day ahead. Cisterns (800 each) are for this.
- **When the store is empty** people start leaving after a quarter of a day, until the rest have enough. Many people without work also makes them leave.
- **Empty buildings** go back to the sand after three days.
- **What the city wants** (`want`, the line under each district button) drives all growth. Homes follow free homes, water and work. Industry and trade follow the number of workers; trade stops at about one job for six people.
- **The game always says what is missing** (`news()`), most urgent first. This came from the user's first city: a ring road that didn't touch the landing pad, where nothing grew and nothing said why.

## Money, spice and the worm (built)

Numbers are constants at the top of `sim.gd` and `sands.gd`.

- **Money:** a city starts with 5,000. Every filled job brings 1 a day and the landers bring 40, which keeps a camp alive but does not make it grow. Roads, water works, spice works and harvesters cost money; water and spice works also cost upkeep. Districts are free to paint.
- **Spice works** (2,000, 12 jobs) stand in the city beside a road and come with one harvester. Each has room for one at first and three later (see Milestones); more cost 1,200, or 600 when the city has none left, so nobody is stuck.
- **Spice fields** come up in the open sand to the south, six at most. Those farther out hold more, their spice is purer (worth up to 60% more), and they are far more dangerous.
- **Spice is played by hand** (built 27 December 2026). Two thirds of a field lies in a few winding veins that nobody can see until the **scout** has flown over it. The player picks the exact spot where a harvester is set down and steers it along the vein, by clicking the sand or drawing a route. Left alone it wanders and fills about half as fast. As it fills it works faster, but a full one takes almost three times as long to pull free.
- **One ship per spice works** carries all of its three harvesters, one at a time. Calling them back makes a queue; the hunted one goes first. A ship can be told to wait beside a harvester. It still answers its works' other calls and takes out the next one, then comes back.
- **Ships that stay outside** (asked for by voice, 29 December 2026). The Harvest tool has a tick, "Ships stay beside them". While it is on, every ship stays out beside the harvester it set down, and a ship with nobody to watch flies to one that stands alone, its own works' first, then the deepest. It is off at first, and on by itself as soon as a **Citadel** stands (asked for by voice, 29 December 2026: a Capital should run its fleets without losing them); the player's own choice always wins. With a Citadel the watch tower also calls at once instead of after 3.5 seconds, and standing orders send no more harvesters than there are ships. The tick is saved with the city, and costs a little noise for every ship that hovers. Every ship can be used for this: the works' own, a ship hall's, and another works' that has nothing to do. The ship beside a harvester is the one that lifts it, and the spice goes to the harvester's own works. 
- **Thumpers from the Citadel** (asked for by voice, 29 December 2026). The Citadel's panel has a tick, "Send thumpers", off at first. When the worm goes for a harvester and the ships can't have everyone near by off the sand in time, a flyer plants a thumper to the side of the field, once for each worm. It costs 300 instead of 200, because nobody has to do it. If everyone is safe before it lands, it turns back and the money comes back. In simulation (60 days, four seeds) it changed little where every harvester has its ship, since hardly any are lost there: about 20 to 30 thumpers, 100 to 160 money a day. With ships going home, losses fell from 16 to 12.
- **Why ship halls seemed useless.** Before 29 December 2026 a ship counted as taken for good once its harvester was home or lost, so a ship hall's ship was hardly ever used. `tests/stages.gd` checks it.
- **The worm** wakes from noise, and deep sand carries it much farther. It goes for whatever is loudest and nearest, and can turn to another harvester when its prey is lifted. First the sand trembles; only where a scout keeps watch does the game know the seconds. In the deep it sometimes comes up close by, with no time to spare. After a meal in the deep it often comes straight back for the next.
- **Ways out:** call the ship; lie still, engines off (it is found about one time in three); or a **thumper** (200), which the worm goes for unless it has heard that trick too often lately.
- **Tested in simulation**, losses per load: one machine in the deep, reacting in 2 seconds, 1 in 66 to 89; reacting in 8 seconds, 1 in 10; three in the deep and only calling the ship, 1 in 3.5; the same with thumpers and lying still, about 1 in 5 to 6; three in the deep, ignoring everything, 1 in 2; near the rock almost none. Two machines halfway out, played well, earn the most. Three at once in the deep came out harsher than the aim below, on purpose: the user asked for real risk.
- **Over 30 days** simulated players reached 4,100 to 5,000 people and lost 1 to 6 harvesters.
- **Known flaw:** two ships brush each other now and then: 8 frames in 9,600 with three ships, 72 with six. They fly at different heights and the later one passes over the other. Nothing passes through a wall.
- "Crews leave by themselves" is gone for now; it comes back as something to unlock.

## Milestones (built 27 December 2026)

Everything is in one table, `game/scripts/stages.gd`.

| Stage | People | Spice brought home | Must be built | Opens |
|---|---|---|---|---|
| Camp | | | | Streets, housing, industry, air wells, one spice works with one harvester |
| Outpost | 100 | 105 | Spice works | Stone houses, trade, cisterns, thumpers, a second harvester |
| Settlement | 2,000 | 700 | Cistern | **Crews follow a scouted vein by themselves**, large houses, great wells, avenues, a third harvester |
| Town | 10,000 | 2,700 | Great well | **Watch towers**, a second spice works |
| City | 20,000 | 9,700 | Watch tower | **Ship halls**, grand blocks, a third spice works |
| Capital | 30,000 | 25,000 | Ship hall | **The Citadel**, all land, any number of spice works |

- **Each stage** also gives money and widens the city's land, shown as a bright line while a building tool is held. Locked tools are not on the toolbar; their key says when they open. Nothing already built is ever taken away.
- **The four steps of help with spice.** Crews that follow a vein gather about 80% of what a steering player does (a wandering crew about half). The spotters of a **watch tower** (6,000) call in the hunted harvester 3.5 seconds after the worm stirs, and with it every other one in the same spice field (asked for by voice, 29 December 2026: the worm often turns to a neighbour). The hunted one goes first, those that lie still are left alone, and "Stay out here" overrules them. One tower covers the whole city. A **ship hall** (20,000) gives the nearest spice works a second ship. The **Citadel** (80,000) gives standing orders to each works: wait, near the rock, or every field, two harvesters at a time. It also keeps ships outside (next point).
- **Standing orders in simulation** (3 works, 9 harvesters, 60 days, 29 December 2026, four seeds each): "every field" with ships staying outside brings about 270 spice a day with three ship halls and 200 with one, and lost 1 harvester in all eight runs together, to about 300 worms. With the tick off and one hall it is 225 a day and 8 to 24 harvesters lost. "Near the rock" brings 30 to 85 a day and lost 1 in four runs. Harvesters the player sends out beyond the number of ships are still in real danger; a careful player with two machines out 130 a day and lost 1 or 2.
- **Pace** of a patient simulated player at normal speed, one day being one minute: Outpost day 5, Settlement day 17 to 19, Town day 43 to 48, City day 84 to 97 (measured 29 December 2026 on three seeds). Two of the three reached Capital, on day 232 and 296; the third stood at 25,700 people on day 330, short of water because it placed its wells badly. Up to City the people decide the pace, after that spice and good wells do.
- **Why these numbers** (asked for by voice, 29 December 2026): a real player had 35,000 people without much trouble, so Capital asks for 30,000 and City for 20,000, with less spice at every stage. Settlement stays at 2,000, because great wells only open there and more would mean dozens of small air wells placed by hand. A Town's land reaches 860 m from the landing pad instead of 740, or it would be full before 20,000 people.
- **Fields half emptied** and left alone are covered by the wind when a new one is due. Before, leftovers slowly filled all six places and spice dried up around day 100.
- **Older cities** get the stage their people and buildings have earned, and the spice that asks for.

## Next (parts 1 and 2 are built; part 3 is proposed, not agreed)

The user's notes after playing step 4: milestones that unlock buildings, a loop that slowly grows, menus in the style of Dune, and spice that is played by hand at first and automated over many hours, with real danger in the far fields.

**What their game showed:** day 372, 130 people and 20,728 money. Nothing asked for that money. Calling back 5 seconds after the warning lost no harvester in 40 simulated games with three machines in the deepest field; ignoring every warning still brought the first three loads home in 40% of them.

**1. Spice by hand, with real danger** (built, see above; this was the plan)
- The player picks the exact spot on a field. Rich veins are hidden until a scout flies over them, and they can steer the harvester along the vein while it works.
- **One carrier serves several harvesters.** Three machines in the deep and one worm means choosing who gets out. This is what makes sending all three a risk.
- The warning is no longer an exact countdown: distant signs first, a better reading with spotters. Worms come faster and closer together in the deep.
- Thumpers can draw the worm away, at a price. Staying longer fills the last part of the hold faster, so greed pays until it doesn't.
- Aim, to be checked by simulation: a careful player loses about 1 deep load in 15, three machines in the deep at once lose one about 1 time in 4, near fields stay fairly safe.

**2. Milestones** (built, see above; this was the plan)
- Six stages from camp to capital, each asking for people, spice delivered and something built. Each unlocks buildings, city land and one step of spice automation.
- Automation arrives in this order: crews follow a vein alone, spotters call them back, a second carrier, then standing orders for whole fleets after many hours. Hand play stays worth more per load.

**3. Menus in the style of the films** (built 2026-12-27, not yet judged by the player; the look is described in the art guide)
- Own design, from the films' interiors and instruments: carved stone and dark metal, thin engraved lines, light from behind, few words. Covers the bars, warnings, milestones, settings and a real start menu.

## The planet (first test built 27 December 2026)
Agreed by voice: one planet you can zoom out to and turn right round, desert between the cities, ships you can find and follow, room for several cities per player. For now it stays on this one planet; other planets, space travel and fighting rival houses come later.
- **Size:** a globe 200 km across, 628 km round, about 126,000 square km. Cities stand about 70 km apart, so there is room for dozens. A flight between the two takes almost five days (five minutes at normal speed).
- **One zoom:** the city's own camera works up to 2.6 km and is unchanged. Beyond that the planet camera takes over, up to 430 km. The ground is the same land all the way; flat city land bends onto the globe while you zoom.
- **Cities:** a new game played alone starts with one city, as in co-op. Games saved before 28 December 2026 keep the grown second one they had. All of a player's cities run at once; only the one you look at is drawn. A city can stand only where its land has been made in advance (`SITES` in `game/scripts/planet.gd`, then `art/build.sh`).
- **Freighters** carry real goods (see Playing together). Each city has one. It rises straight up, keeps at least 190 m above every mountain on its way, and turns while it rises and lands. `bench=flight` checks every route. The camera is tied to the ship it follows, so uneven frames never make it shake.
- **Controls:** wheel or Tab to go out and back, click a city to fly there, click a ship to follow it, drag to turn, W A S D to move. A city's label warns when a worm hunts there.
- **Saving:** both cities, the ship and its place are saved. Older saves open as before and simply gain the planet.
- **Known limits:** mountains far from any city look soft from close by.

## Playing together (first version built 28 December 2026)
Agreed by voice: one to four players on one planet, a camp each, one player hosts, and goods can be sent between cities. Rival houses run by the computer, war, alliances, a moving market and other planets come later; every city, ship and cargo already has an owner so they can be added.

**For the player**
- **Start menu, Play together:** type a name, open a world or join one. Worlds on the same network show up by themselves. Over the internet the host's router is asked to let friends in, and the host gets a ten-letter code to send. A plain address works in the same field.
- **Four lands, one each:** the High Shelf (a bit of everything), the Red Basin (spice pays 1.5 times, wells catch 0.6), the Crossing (jobs pay 1.35 times, spice 0.8), the North Rim (wells catch 1.6 times, spice pays 0.55). The differences are there to make trade worth it. Playing alone has none of them.
- **Cargo (Enter):** choose where, and how much spice, water and money. A freighter holds 800 of spice and water together; money weighs nothing. "Keep sending it" repeats the load whenever the city can spare it. Spice works can keep half or all of their spice instead of selling it. You can also ask a friend for goods; they get a message with a button that sends them.
- **Water that arrives** waits in barrels and tops up the city's store, so it counts when the city is short. Spice counts for a milestone once, for the first city it is sent to, not again when it is passed on.
- **A friend's city** can be visited and watched live, not built in.
- **Time is shared.** Anyone may pause or change speed, and everyone reads who did it. A worm, a storm or a milestone brings the game back to normal speed, unless the player whose city it is has chosen "Keep the speed" in Settings ("When danger comes").
- **A city rests while its player is away.** Nothing goes wrong in it, and freighters that arrive wait to be unloaded. Friends can come and go, and find their city as they left it.
- **The world is saved on the host's computer**, a file for each world, apart from the city played alone, which is never touched.

**For the code**
1. City state is plain data, every change is a command, and steps are fixed. The same commands at the same steps make the same city.
2. **Each player's computer runs that player's own city** (`realm.gd`), so building never waits for the network and the host's Mac doesn't carry four cities. The host decides everything between cities: who holds what, the freighters and the pace (`planet.gd`).
3. A visitor's computer runs a copy of the city, fed with its owner's commands five times a second. A fingerprint is compared each time; if a copy has gone wrong, a full picture of the city sets it right.
4. `link.gd` is the network: small messages over UDP, no server and no account. A guest is trusted only about their own city. A secret kept on each computer brings a player back to their city; only the host sees it.
5. Before a host closes the world, every guest's latest city is collected.

**Limits**
- Everyone needs the same version of the game. The game checks and says which two versions met.
- A Mac and a Windows PC may round numbers a hair differently. A visited city is then set right at most every 6 seconds. Not tried with a real PC yet.
- Joining over the internet needs a router that lets games open a port, and has not been tried with a real router.
- A code holds the host's internet address, so it should go only to friends. The game says so.
- If the host's computer crashes, up to about a minute and a half of play is lost.

## Sky and weather (asked for by voice; built 28 December 2026, version 0.7.0; storm and gauges redone in 0.7.1)
- **Water map.** While an air well or great well is held, the ground shows what it would catch there: rust where buildings block the air, dull green for the normal share, bright blue where the air is damp. Damp air covers about a quarter of the land and gives up to half as much again (`Sim.damp`). Never more than the game really pays: a test compares the two.
- **Day and night.** One clock for the whole planet (`Realm.sky`), 15 real minutes a day, 8 to 20 with a slider: on the page that opens a shared world (the host decides), and in Settings for your own city. It runs in real time, does not speed up with the game, and stops when the game is paused. Midday, low sun and night are exactly the looks tuned by hand; dawn, morning and dusk lie between them (`daylight.gd`). The counter in the bar still counts the city's short days (a minute at normal speed); renaming it is still the user's choice.
- **Sandstorm.** The first after 14 short days, then every 12 to 20, with a day's warning. A wall of dust comes in from the open desert: a real volume (`duststorm.gd`, `shaders/duststorm.glsl`), walked through on a coarse 3-D grid before the camera, with billows that roll and shade themselves. It stays thin between the player and what they look at, so the city can always be played. Wells catch half, no ship flies (freighters wait), the worm hears nothing, and a harvester left out has a 30% chance to be buried. Fresh spice comes up afterwards.
- **Dry wind.** Bleached air, sand streaming over the ground, bending palms. The store in the top bar shows in orange what this wind will still take, and each cluster of cisterns has a small, quiet level gauge (the user asked for it to be subtle: no numbers). A storm and a dry wind never come together.
- **Shadows and speed.** Stored sunlight now comes in pairs: the next is worked out in strips over about three seconds, for where the sun will be, and the picture fades to it. Measured at 4K: almost nothing for that and for the dry wind, 1.8 ms a frame while a storm is near.

## Sound (built 30 December 2026, version 0.10.0, not yet judged)
- **Quiet first.** The desert is nearly silent, so the worm, the storm and the machines feel huge when they come. You hear what you look at: machines close by, only wind and a far murmur from high up, one low drone over the whole planet.
- **It tells nothing the screen does not.** Every warning can be read as well, so the game can be played without sound.
- **A pause** silences machines and people. Wind and menus go on. At higher speeds nothing sounds faster.
- **One danger, one horn.** It blows once for each worm, however often the message changes. While a worm strikes, the surroundings step back.
- **Playing together** everyone hears only what is on their own screen.
- **Volumes** are in the settings: everything, surroundings, effects and menus. Music has a place but no music yet.
- What plays where, and how it is built: [sounds.md](sounds.md).

## The deep desert (all four stages, built 28 and 29 December 2026, not yet judged)
Asked for by voice: something to do after the last milestone that looks and plays differently from the cities in the north, is more dangerous and more rewarding, and needs the player's hand. Agreed stages: **1 founding and the refuge itself (built)**, **2 gathering and storage (built)**, **3 convoys and dangers (built)**, **4 the desert people and new resources (built)**. Names in the game are our own, none from the books or films.

- **Founding.** A Capital with a Citadel can send 24 people, 200 water and 12,000 money to one of four places (the button is on the Citadel, on the planet and in a message). They walk for 3 to 5 days and can be watched on the planet. One refuge for each player, one player on each place. Ships and freighters never fly there.
- **Four places** (`Planet.SITES`, 4 to 7): the Broken Crown (a bowl with one gate), the Long Shadow (a cleft: much dew, but the sand carries noise), the Hidden Rooms (closed hollows: quiet and dry), the Quiet Teeth (towers in open sand: good for crafts, open to the worm).
- **What is different** (`refuge.gd`, a kind of `Sim`): no streets, districts or money. Pieces are put down one by one round a hearth and paid for in supplies, which people use up and craft halls make. Water is dew, caught by snares.
- **Noise.** Everything that works makes noise, and the sand bears only so much of it. Above that the worm stirs and comes for the loudest thing it can reach. While building, red sand shows where it can go; rock keeps it out. Where the worm can't reach, the rock also holds the noise: only 30% of it gets out. A shade net lets out 20% of what lies under it, and the two count together, so a refuge behind rock and under nets can grow to 400 people and stay below what the sand bears (asked for by voice, 30 December 2026: such a refuge made 44 of 11 and now makes about 7). People count too, by where they live. The danger is meant to lie outside: in the open, and with parties on the sand. **Lie still (L)** stops all noise, and all work, until the worm loses the trail; people who lie still need 40% less water, and the dew snares go on catching half, with nobody to empty them.
- **Storms** take people who have no shelter, and tents without a shade net.
- **Milestones:** Hiding place, Refuge (50 people, a craft hall), Stronghold (120, a still house), Hidden city (280, a rock hall). Rock halls need a cliff: blue marks show where one fits while a hearth or a rock hall is held.
- **Never a dead end:** six people always stay, so a refuge can be saved from any state.
- **Look:** darker, redder rock and stone, cloth and low walls, thicker air, people on foot. The same lighting as everywhere.
- **Gathering (stage 2).** Things turn up in the land round a refuge every day or two, at most a few minutes' walk away: **spice in the sand** (45 to 110), **wrecks** (90 to 220 supplies) and **dew hollows** (90 to 200 water). Six people walk there, gather and carry it home. One party at first, a second at Refuge, a third at Stronghold, a fourth in the Hidden city. Until Stronghold a full party waits to be called home by hand; after that it comes by itself.
- **The risk.** People at work on open sand can be heard, and so can their steps. If the worm comes for a party there is time to act: call them home (Z), lie still (L), or lose them. **Stepping softly** is silent and takes twice as long. Things on rock are safe from it. A storm kills people caught outside, covers some finds and uncovers others.
- **Storage (stage 2).** The hearth holds 400 supplies and 40 spice. A **cellar** (from Refuge on) adds 400 and 150. What doesn't fit is lost, and the game says so; nothing already stored is ever taken away.
- **What spice is for.** It can be shared out at the hearth or a cellar: people get a quarter more done while it lasts, for 0.05 spice a head each day. The rest goes to the city by convoy.
- **Convoys (stage 3).** From the milestone Refuge on, 6 to 20 people can walk to their own city and back (**U**). Each hauls 15 of anything. The city buys their spice at 40 money each, and sells them supplies at 15; it gives water it can spare, and newcomers who want to come along. One convoy at a time, a second at Stronghold, a third in the Hidden city. While they are away they neither work nor eat at home. It can be called home (Z) only while it is still in the refuge's own land.
- **Two ways.** Over the open sand takes three to four days, along the rock half as long again and is much safer. More people haul more and are heard more easily.
- **What happens on the way** is asked, not decided for the player. The game slows down, a card shows the choices with their chances in plain words, and there is a minute to answer. After that they do the careful thing, a little too late.
	- **A worm has their trail:** lie still (85 of 100 on sand, 95 along the rock), set a thumper (96, and it is used up), or run for the rock (55 and 80, less with heavy sledges).
	- **A storm:** dig in (92 and 97, takes half a day or more) or race it to the rock (45 and 65).
	- **Something in the sand:** 25 to 70 spice or supplies, but in one of four cases a worm hears them dig.
	- When it goes badly, a quarter to two thirds of the people die, and what they hauled is lost with them. Water of those a storm took goes home with the others; a worm leaves nothing.
- **Earned help.** From Stronghold a convoy can be told to go again and again. Those from the Hidden city dig in for a storm without asking.
- **What it costs, measured over 60 journeys there and back:** careful answers lose 13 people in 100 over open sand and 5 along the rock, always running and racing 73, never answering 28.
- **The desert people (stage 4)** have always lived here. Their door stands in a cliff 120 m or more from the hearth, on every one of the four places. The game looks for a walk of about 270 m that ends at real, steep rock, so that the door is easy to miss. Before they know the refuge, a click on it says only that nobody answers. Every two to four days some of them walk over, stop in front of the first buildings and wait a minute and a half. The game slows down and a card asks how to meet them (`folk.gd`).
	- **What brings them:** their water is gone, someone is hurt, the noise of the refuge, worm teeth in its store, trade, a place one of them knows, or a few young people who want to stay. What they ask for grows with the refuge. Nobody answering is an answer too, and a small insult when they came in need.
	- **A promise** of three days without waking a worm is worth more than any gift, and breaking it costs nearly as much.
	- **Trust** goes from Strangers through **Known** (20: their door, trade, weaving halls) and **Guests** (50: sand tents; walking without rhythm, so that stepping softly is nearly as fast as walking; a guide with every convoy, who halves the danger of worms) to **Friends** (80: riding the worm). What has been learned is never taken away. Below -9 they feel **wronged** and take water by night, never the last of it.
	- **The player can go to them too:** six people carry 60 water to their door as a gift (it counts for less when repeated within a few days), or in trade for dew suits, or bring them the teeth of a worm.
	- **Pace** (`tests/friends.gd`): a player who gives what is asked for and brings gifts is Known around day 5 to 12, a Guest around day 20 and a Friend between day 26 and 35. One who gives as little as possible needs twice as long or never gets there.
- **Dew suits (new resource).** A weaving hall (130 supplies, 8 people) makes three a day, each out of 4 supplies and one spice, for everyone and a hundred more. Whoever wears one needs half the water, and a storm takes half as many of them, at home and on the way. Suits wear out slowly, 1.5% of those worn a day. The city pays 150 money for one.
- **Sand tents** (asked for by voice, 30 December 2026). As Guests, a refuge can build a **tent hall** (160 supplies, 6 people). Every party and convoy that sets out while one stands takes sand tents along. Just before a storm they dig themselves in, three to a tent, with a tube up to the air, and go on when it is over. In the open a storm takes a whole party of six; under the sand it takes hardly anyone (3% of that), and no worm hears them. A convoy that digs in comes through 99 times of 100. Before that, storms stay as deadly as they were, on purpose, and a find says when a storm would come before the party is back.
- **Worm teeth (new resource).** A worm that strikes leaves one to three in the sand in six of ten cases, and old ones turn up like other finds. There are three things to do with them, and each excludes the others: give them back (7 trust each), sell them to the city (700 money each, and 6 trust lost), or, as Friends, have a craft hall make a set of **hooks** out of four teeth and 60 supplies.
- **Riding the worm.** A convoy with hooks can go "on the back of a worm": the riders walk to open sand well away from the refuge, plant a thumper, wait beside it and climb up. It takes under a third of the time, and no other worm comes near. One in twelve times somebody falls. On the way the worm can grow tired: climb down and walk on, which is safe, or hold on (72 of 100). They ride home again with the same hooks.
- **Someone lost.** Now and then a person lies hurt out in the sand for a few days. Bringing them home is worth more trust than a gift of water.
- **Neither resource is the rare one** of the long-term roadmap. What that is, is still open.
- **Close to the desert of the films**, as asked by voice: rhythm calls the worm, so people walk in file with an uneven step, lie still, or leave it a thumper to go to. Nobody lives through a great storm in the open. No water is left behind. No ship flies in the deep, so everything goes on foot with sledges.
- **On screen** a convoy is a marker while it walks, and people and sledges whenever it stands still. It then stands on the nearest open sand beside its way, and a storm that comes for it is the same body of dust as over a city.
- **In a shared world** the host decides what happens on the way, only the owner of a convoy is asked, and a convoy waits while its player is away.
- **These rules had no written plan**, only the names of the stages. Those of stages 2 to 4 were chosen on 29 December 2026 while building them, so everything here is open to change.
- **Not there yet:** a convoy can't be robbed, sent to another player's city, or met on its way by someone else.
- **Checked by** `game/tests/refuge.gd`, `game/tests/gather.gd`, `game/tests/convoy.gd` and `game/tests/folk.gd` (rules on all four places), `tests/coop.gd` (founding, visiting and convoys with four players), `bench=refuge`, `bench=convoy` and `bench=folk` (the whole way in the real game, with pictures). At 4K a frame takes about as long as in a city, 8.5 to 9.6 ms.

## Long-term roadmap (agreed by voice, 28 December 2026)
The order the game grows in. Each step is planned and ordered on its own; only the first two are under way. Names in the game stay our own, none from the books or films.

1. **Home city**, from camp to Capital and its Citadel. Built.
2. **Deep desert refuge**, in four stages (see above). Stages one to three are built.
3. **Research stations at the poles**, small outposts rather than cities. They bring in a new, rare resource that makes space travel possible.
4. **The fleet city**, a second full city, bigger than the first and built around the new resource. The first city grows towards its Citadel; this one grows towards a fleet: many small ships, carried together inside one huge carrier ship.
5. **The navigator.** The carrier needs someone who can guide it through space. The player gathers enough spice to fill a tank in which a person becomes one, so spice is worth more than money.
6. **Leaving the planet:** trade between worlds, and later war. The rival houses run by the computer and the moving market belong here, as the other side of that trade and war.

**To decide later:** what the rare resource is (one idea: a very pure form of spice), whether the navigator is made once or can grow with the fleet, and names for the carrier, the navigator and the stations.

## Asked about, not ordered
- **Further ordinary cities** (asked about, not ordered): there is no way to found one. Suggested: from the City stage, paid with a freighter of money, water and settlers, once more land has been made.

## Still open
- Further ordinary cities, rival houses, war, alliances and a market: agreed for later, not planned yet.
- Names for the four lands and the game itself are placeholders until the user picks.
