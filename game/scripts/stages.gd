class_name Stages
## How a camp becomes a capital. Each stage asks for people, spice brought in and one building, and opens tools, land and a step of help with the spice.
## Plain data: Sim reads it to allow or refuse commands, the milestone panel reads it to explain itself.
## land: metres from the landing pad. grow: how far buildings may rise. yards: spice works allowed. berths: harvesters in each.
const LIST := [
	{name = "Camp", people = 0, spice = 0, piece = "", land = 300.0, grow = 1, yards = 1, berths = 1, gift = 0, opens = ["street", "homes", "industry", "airwell", "spiceworks", "scout", "harvest", "clear"], news = []},
	{name = "Outpost", people = 100, spice = 105, piece = "spiceworks", land = 420.0, grow = 2, yards = 1, berths = 2, gift = 1000, opens = ["trade", "cistern", "thumper"], news = ["Stone houses replace the tents", "Trade districts, and cisterns for dry winds", "Thumpers, to draw the worm away", "Room for a second harvester"]},
	{name = "Settlement", people = 2000, spice = 700, piece = "cistern", land = 560.0, grow = 3, yards = 1, berths = 3, gift = 2000, opens = ["avenue", "greatwell"], news = ["Crews follow a scouted vein by themselves", "Large houses and great workshops", "Great wells and avenues", "Room for a third harvester"]},
	{name = "Town", people = 10000, spice = 2700, piece = "greatwell", land = 860.0, grow = 3, yards = 2, berths = 3, gift = 4000, opens = ["watchtower"], news = ["Watch towers: when the worm comes, their spotters call in the whole field", "A second spice works"]},
	{name = "City", people = 20000, spice = 9700, piece = "watchtower", land = 950.0, grow = 4, yards = 3, berths = 3, gift = 8000, opens = ["shiphall"], news = ["Ship halls: a second ship for a spice works", "Grand blocks of flats", "A third spice works"]},
	{name = "Capital", people = 30000, spice = 25000, piece = "shiphall", land = 1e6, grow = 4, yards = 99, berths = 3, gift = 20000, opens = ["citadel"], news = ["The Citadel: whole fleets run themselves, with a ship beside every harvester", "People for the deep desert: found a hidden refuge", "All the land you can reach", "As many spice works as you like"]}]
const LAST := 5
const CENTRE := Vector2(0.0, 44.0) # the landing pad, in metres
const FOLLOW := 2                  # from this stage on, crews follow a vein by themselves
static func opened(stage: int, tool: String) -> bool:
	for i in stage + 1: if tool in LIST[i].opens: return true
	return false
## The stage that opens a tool.
static func opens_at(tool: String) -> int:
	for i in LIST.size(): if tool in LIST[i].opens: return i
	return 0
