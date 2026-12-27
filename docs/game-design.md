# Game design notes

Read this before building any game mechanics.

## Decided by the user

- Dune-inspired city builder with Cities: Skylines 2-style mechanics, plus a 4X layer.
- **Co-op for 1 to 4 players** (26 December 2026). "Probably", so the upper number may change. Playing alone must work too.

- **The order of work** (agreed 27 December 2026), each step playable: 1 bare rock and a camp, 2 roads and districts, 3 water and people, 4 spice and the worm, 5 co-op, 6 planet map. Steps 1 to 4 are built.
- **All architecture follows the Dune films**, including small things like tents and stores: sloped heavy walls, blunt single masses, deep slots, little ornament.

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
- **One ship per spice works** carries all of its three harvesters, one at a time. Calling them back makes a queue; the hunted one goes first. The ship can be told to wait beside a harvester, and is then no use to the others.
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
| Outpost | 60 | 150 | Spice works | Stone houses, trade, cisterns, thumpers, a second harvester |
| Settlement | 250 | 1,000 | Cistern | **Crews follow a scouted vein by themselves**, large houses, great wells, avenues, a third harvester |
| Town | 900 | 4,000 | Great well | **Watch towers**, a second spice works |
| City | 2,200 | 14,000 | Watch tower | **Ship halls**, grand blocks, a third spice works |
| Capital | 4,000 | 36,000 | Ship hall | **The Citadel**, all land, any number of spice works |

- **Each stage** also gives money and widens the city's land, shown as a bright line while a building tool is held. Locked tools are not on the toolbar; their key says when they open. Nothing already built is ever taken away.
- **The four steps of help with spice.** Crews that follow a vein gather about 80% of what a steering player does (a wandering crew about half). The spotters of a **watch tower** (6,000) call the ship 3.5 seconds after the worm stirs; "Stay out here" overrules them. A **ship hall** (20,000) gives the nearest spice works a second ship. The **Citadel** (80,000) gives standing orders to each works: wait, near the rock, or every field, two harvesters at a time.
- **Standing orders in simulation** (3 works, 9 harvesters, 60 days): "every field" brought about 300 spice a day and lost 9 to 11 harvesters; "near the rock" 49 a day and lost none; a careful player with two machines out 130 a day and lost 1 or 2.
- **Pace** of a patient simulated player at normal speed, one day being one minute: Outpost day 4, Settlement day 11 to 13, Town day 38, City day 115 to 118, Capital about day 280. Real players will be slower. One of three did not reach Capital in 300 days.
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

## What co-op means for the code

Rules 1, 2 and 4 are built and tested: two copies given the same commands at the same steps make exactly the same city.

1. **Keep the simulation apart from the picture.** City state lives in plain data with no scene nodes in it. The 3D view only reads it.
2. **Every change is a command** (place road, zone area, send harvester). Clicks never edit the city directly. Solo play uses the same path, so co-op is not a second version of the game.
3. **One player hosts and their game decides.** Others send commands and receive the results. Solo is simply hosting with no guests.
4. **Fixed simulation steps**, separate from the frame rate, with pause and speed shared by everyone.
5. **Send decisions, not details.** Buildings, resources and events are synced. Walking people, dust and traffic are decoration that each computer makes for itself.
6. **Test with two copies running from the first mechanic on.**

Cost to watch: the host runs the simulation and draws at 4K 60 on an 8 GB Mac, so the simulation needs its own time limit per frame.

## Still open

- **One shared city** is assumed (told to the user, not objected to). Every road and zone stores who laid it, so one city each stays possible.
- Is money and water shared or separate?
- Who can pause or change speed?
- Can a friend join a game already in progress?
