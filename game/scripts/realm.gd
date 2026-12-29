class_name Realm extends RefCounted
## A whole game: the planet, the cities, and who plays which. Alone, every city runs here. In a shared world each player's computer runs that player's own city,
## so building never waits for the network. The host's computer decides everything between cities: who holds what, the freighters and the pace of time.
## A friend's city is kept as its last picture (`kept`). While you visit it, a copy runs here too, fed with their commands (`follow`).
const MEND := 6.0 # seconds between whole cities at most: a Mac and a PC may round differently, and a copy that is a hair off still looks right
var rules := Planet.alone(); var me := 0; var shared := false; var link: Link = null; var name := ""
var sims := {}                  # city -> Sim, for every city that runs here
var kept := {}                  # city -> what Sim.save() gave, for those that don't
var sums := {}                  # city -> the few numbers everyone sees
var here: Array[int] = [0]      # players who are in the game now
var follows := {}               # city -> {base, upto, orders, fresh, since}: friends' cities being visited
var sky := 0.40; var long := 15.0 # the time of day, 0 to 1 from midnight, and the minutes a whole day takes. Everyone shares it
var pace := 1; var left := 0.0; var drift := 0.0; var cur := 0; var waiting := {}; var slowed := ""
var news: Array[Dictionary] = [] # {text, level, acts, until}
var blank := func(_j: int) -> Variant: return null # the bare land of a city, once it has been read: Sim or null
var fresh := func(_j: int) -> void: pass           # a city's look from afar has changed
var show := func(_j: int) -> void: pass            # take the camera to a city
var plan := func() -> void: pass                   # open the expedition
var hinted := false
static func world(host_name: String, title: String) -> Realm:
	var r := Realm.new(); r.rules = Planet.new(); r.rules.players = [{name = host_name}]; r.shared = true; r.name = title; return r
func mine(j: int) -> bool: return j >= 0 and rules.cities[j].who == me
func home() -> int: var h := rules.held(me); return h[0] if not h.is_empty() else -1
func decides() -> bool: return link == null or link.host
func online(who: int) -> bool: return who in here
func player(who: int) -> String: return rules.players[who].name if who >= 0 and who < rules.players.size() else ""
func now() -> float: return Time.get_ticks_msec() / 1000.0
func tell(text: String, level := 0, acts := [], long := 14.0) -> void:
	news = news.filter(func(n): return n.text != text); news.append({text = text, level = level, acts = acts, until = now() + long}); if news.size() > 6: news.pop_front()
## The latest message, or an empty one.
func word() -> Dictionary: var t := now(); news = news.filter(func(n): return n.until > t); return news[-1] if news.size() else {}
func hush(text: String) -> void: news = news.filter(func(n): return n.text != text)

# ---- time ----
var sky_off := 0.0 # how far this computer's sky is from the host's, made up for bit by bit
func take_sky(at: float, minutes: float) -> void:
	long = clampf(minutes, 1.0, 60.0); var d := wrapf(at - sky, -0.5, 0.5); if absf(d) > 0.01: sky = fposmod(at, 1.0); sky_off = 0.0
	else: sky_off = d
var keep_pace := false # the player's own choice: nothing that happens in their cities slows the game down (Settings, "When danger comes")
func set_pace(i: int) -> void:
	i = clampi(i, 0, Sim.SPEEDS.size() - 1)
	if decides(): pace_is(i, me)
	else: link.tell({do = "pace", to = i})
func pace_is(i: int, who: int) -> void:
	if i == pace: return
	var was := pace; pace = i; for j in sims: sims[j].speed = i
	if link and link.host: link.all({do = "pace", to = i, who = who})
	if shared and who != me: tell("%s %s." % [player(who), "paused the game" if i == 0 else "started the game again" if was == 0 else "set the speed to %s" % ["", "normal", "three times", "eight times"][i]])
func run(dt: float) -> void:
	if not keep_pace: for j in sims: if mine(j) and sims[j].speed != pace and (j == cur or shared): set_pace(sims[j].speed); break
	left = minf(left + dt * Sim.RATE * Sim.SPEEDS[pace] + (drift * dt if pace else 0.0), 6.0); rules.waits = not decides(); rules.resting.clear(); for p in rules.players.size(): if not online(p): rules.resting[p] = true
	if pace: sky = fposmod(sky + dt / (long * 60.0) + sky_off * minf(dt, 1.0), 1.0); sky_off *= 1.0 - minf(dt, 1.0)
	if decides():
		rules.closed.clear(); for j in rules.cities.size(): if rules.cities[j].who >= 0 and (sims[j].storm() if sims.has(j) else online(rules.cities[j].who) and sums.get(j, {}).get("storm", false)): rules.closed[j] = true
	while left >= 1.0: left -= 1.0; rules.step()
	for j in sims:
		var s: Sim = sims[j]; s.speed = pace
		if mine(j): s.run(dt)
		elif follows.has(j) and follows[j].fresh:
			var f: Dictionary = follows[j]
			if not s.follow(dt, f.upto, f.orders) and now() - f.get("mended", -99.0) > MEND: f.mended = now(); f.fresh = false; link.tell({do = "lost", j = j}) # it went wrong: ask for the whole city again
			elif follows[j].upto - s.tick > 400: follows[j].fresh = false; link.tell({do = "lost", j = j})
		if j != cur: s.added.clear(); s.removed.clear()
	for j in sims: # a refuge calls out, wherever you are
		if mine(j) and sims[j] is Refuge and not sims[j].cry.is_empty():
			for c in sims[j].cry: if j != cur or c.level < 2: tell(c.text, c.level, [["Show me", _look.bind(c.text, j)]] if j != cur and c.level else [], 25.0 if c.level else 14.0); if (c.level == 2 or c.get("asks", false)) and pace > 1 and not keep_pace: set_pace(1)
			sims[j].cry.clear()
	if not hinted and Expedition.ready_for(self) and sims[home()].can_found() == "": hinted = true; var t := "Your Citadel can now send people into the deep desert."; tell(t, 0, [["Choose a place", func() -> void: hush(t); plan.call()], ["Later", func() -> void: hush(t)]], 90.0)
	_unload(); _again(); _convoys(dt)
func _look(text: String, j: int) -> void: hush(text); show.call(j)
## Which of a friend's cities this computer looks at.
func follow(j: int, on: bool) -> void:
	if on == follows.has(j) or mine(j): return
	if on: follows[j] = {base = {}, upto = 0, orders = [], fresh = false, since = now()}
	else: follows.erase(j)
	if link: link.watch(j, on)
	if not on and sims.has(j): sims.erase(j)
## A copy of that city, made as soon as both its land and its state are here. Without news from its player it stands as it was last seen.
func shade(j: int) -> bool:
	if sims.has(j): return true
	if not follows.has(j) or not kept.has(j): return false
	var b: Variant = blank.call(j); var f: Dictionary = follows[j]; if b == null or f.base.is_empty() and link and online(rules.cities[j].who) and now() - f.since < 2.0: return false
	var s := Sim.like(b); s.restore(kept[j] if f.base.is_empty() else f.base); s.added.clear(); s.removed.clear(); s.speed = pace; sims[j] = s; f.base = {}; return true
## A picture of a friend's city has come in.
func take(j: int, data: Dictionary) -> void:
	kept[j] = data; if decides(): rules.got(j, data.get("trade", {}).get("got", 0))
	if follows.has(j) and not follows[j].fresh:
		var f: Dictionary = follows[j]; f.fresh = true; f.orders = []; f.upto = data.tick; f.base = data
		if sims.has(j): mend(sims[j], data); f.base = {}
	fresh.call(j)
## Set a running copy right, touching only the buildings that differ, so the picture hardly shows it.
static func mend(s: Sim, data: Dictionary) -> void:
	var was: Array[Dictionary] = s.removed.duplicate(); var rev := s.sands.rev; s.removed.clear(); s.added.clear(); s.restore(data); s.sands.rev = rev + 1; var old := {}; for h in s.removed: old[h.id] = h
	var same := {}; for id in s.added: var h: Dictionary = s.houses.get(id, {}); if old.has(id) and old[id].piece == h.piece and old[id].x == h.x and old[id].z == h.z: same[id] = 1
	s.added = s.added.filter(func(id): return not same.has(id)); s.removed = was + s.removed.filter(func(h): return not same.has(h.id))
## What everyone may see of a city from anywhere.
func sum(j: int) -> Dictionary:
	if not sims.has(j) or not mine(j): return sums.get(j, {}) if not sims.has(j) or sums.has(j) else of(sims[j])
	return of(sims[j])
static func of(s: Sim) -> Dictionary: return {people = s.people, stage = s.stage, money = int(s.money), water = int(s.water + s.barrels), holds = int(s.holds), stock = int(s.stock), dry = s.short > 0.02, storm = s.storm(), wind = s.dry(), hunt = s.sands.worm.get("state", "") == "hunt", day = s.day(), got = s.got, deep = s is Refuge, rank = s.rank().name}
static func of_save(d: Dictionary) -> Dictionary: # the same, from a city that isn't running
	var n := 0; for h in d.houses: n += h.people
	var t: Dictionary = d.get("trade", {}); return {people = n, stage = d.get("stage", 0), money = int(d.get("money", 0)), water = int(d.get("water", 0) + t.get("barrels", 0.0)), holds = 0, stock = int(t.get("stock", 0)), dry = false, hunt = false, day = int(d.tick) / Sim.DAY + 1, got = t.get("got", 0), deep = d.has("refuge"), rank = (Refuge.STEPS if d.has("refuge") else Stages.LIST)[d.get("stage", 0)].name}

# ---- cities ----
## Start or carry on the city at j, which this player holds. b: its bare land.
func settle(j: int, b: Sim) -> Sim:
	var s := Sim.like(b); var from: Dictionary = kept.get(j, {})
	if from.is_empty() or not s.restore(from):
		s = Sim.like(b); s.start_camp(); var p: Dictionary = Planet.SITES[j]; if shared or Planet.deep(j): s.gift = {air = p.air, spice = p.spice, work = p.work, quiet = p.get("quiet", 1.0)}
		if Planet.deep(j): var t := "Your people have reached %s." % p.land; tell(t, 1, [["Show me", _look.bind(t, j)]], 90.0)
	s.speed = pace; sims[j] = s; kept.erase(j); return s
## Every city as it is now, to be written to disk.
func cities() -> Dictionary:
	var out := kept.duplicate(); for j in sims: if mine(j): out[j] = sims[j].save()
	return out

# ---- goods ----
## Load your freighter at city j and send it off. Returns why not, or "".
func send(j: int, to: int, load: Dictionary, again := false) -> String:
	var s := rules.ship_of(j)
	if not mine(j) or not sims.has(j) or s.is_empty(): return "You have no freighter here."
	if s.busy or waiting.has(s.id): return "Your freighter is still under way."
	if Planet.deep(to): return "No freighter can fly into the deep desert. The storms would tear it apart."
	if to == j or to < 0 or rules.cities[to].who < 0: return "Choose where it should go."
	var l := {spice = int(load.get("spice", 0)), water = int(load.get("water", 0)), money = int(load.get("money", 0))}; var c: Sim = sims[j]
	if l.spice + l.water + l.money < 1: return "Choose something to send."
	if l.spice + l.water > Planet.HOLD: return "A freighter holds %d." % Planet.HOLD
	l.fresh = maxi(l.spice - ceili(c.foreign), 0); if c.order({do = "load", who = 0, spice = l.spice, water = l.water, money = l.money}) == 0: return "Your city doesn't have that much."
	var o := {do = "fly", who = me, ship = s.id, to = to, load = l, again = again}
	if decides():
		if rules.order(o) == 0: _refund(j, l); return "The freighter could not leave."
	else: waiting[s.id] = [j, l]; rules.order(o); link.tell(o); link.soon[j] = true
	return ""
func _refund(j: int, l: Dictionary) -> void: if sims.has(j): sims[j].order({do = "unload", who = 0, n = 0, spice = l.spice, water = l.water, money = l.money, fresh = 0})
## Send people from city j to found a refuge. Returns why not, or "".
var leaving := -1 # the city they left from, until the host has let them go
func found(j: int, to: int) -> String:
	if not mine(j) or not sims.has(j) or sims[j] is Refuge: return "Only a city can send people out."
	if rules.refuge(me) >= 0: return "You have a refuge already."
	if not rules.trek_of(me).is_empty() or leaving >= 0: return "Your people are on their way already."
	if not Planet.deep(to) or rules.cities[to].who >= 0 or rules.treks.any(func(t): return t.to == to): return "Someone else is there, or on the way."
	var why: String = sims[j].can_found(); if why != "": return why
	sims[j].order({do = "outfit", who = 0}); var o := {do = "found", who = me, from = j, to = to}
	if decides():
		if rules.order(o) == 0: stayed_home(j); return "They could not leave."
	else: leaving = j; link.tell(o); link.soon[j] = true
	return ""
func stayed_home(j: int) -> void: if sims.has(j): sims[j].order({do = "outfit", who = 0, back = true})
## The host says a freighter could not leave: the goods go back into the stores.
func refused(id: int) -> void: if waiting.has(id): _refund(waiting[id][0], waiting[id][1]); waiting.erase(id); tell("The freighter could not leave. Its goods are back in your stores.", 1)
func repeat(j: int, on: bool) -> void:
	var s := rules.ship_of(j); if s.is_empty(): return
	var o := {do = "again", who = me, ship = s.id, on = on}; rules.order(o); if not decides(): link.tell(o)
static func goods(l: Dictionary) -> String:
	var w := []; for q in [["spice", "%s spice"], ["water", "%s water"], ["money", "%s money"]]: if int(l.get(q[0], 0)) > 0: w.append(q[1] % Builder._big(l[q[0]]))
	return "nothing" if w.is_empty() else w[0] if w.size() == 1 else ", ".join(w.slice(0, -1)) + " and " + w[-1]
func _unload() -> void:
	for j in rules.mail:
		if not mine(j) or not sims.has(j): continue
		for m in rules.mail[j].duplicate():
			if m.n <= sims[j].got: continue
			if sims[j] is Refuge:
				var l: Dictionary = m.load; sims[j].order({do = "arrive", who = 0, n = m.n, id = l.get("convoy", 0), crew = l.get("n", 0), guests = l.get("guests", 0), spice = l.get("spice", 0.0), supplies = l.get("supplies", 0.0), water = l.get("water", 0.0), dressed = l.get("dressed", 0), hooks = l.get("hooks", false)}); if link: link.soon[j] = true
				if l.get("n", 0) == 0: tell(l.get("last", "Nobody came back from your convoy."), 2, [], 40.0)
				else: tell("Your convoy is back at the edge of %s." % rules.cities[j].land, 0, [["Show me", show.bind(j)]] if j != cur else [])
				continue
			sims[j].order({do = "unload", who = 0, n = m.n, spice = m.load.spice, water = m.load.water, money = m.load.money, fresh = m.load.fresh}); tell("Your convoy has reached %s. The city's buyers gave %s money for %s." % [rules.cities[j].name, Builder._big(m.load.money), m.load.sold if m.load.sold is String else "%d spice" % m.load.sold] if m.load.has("sold") else "%s brought %s to %s." % ["A freighter from " + rules.cities[m.from].name, goods(m.load), rules.cities[j].name]); if link: link.soon[j] = true
		if decides(): rules.got(j, sims[j].got)
## Freighters that keep running the same load leave again once the city can spare it: water only while a day's worth stays behind.
func _again() -> void:
	for s in rules.ships:
		if s.who != me or s.busy or s.again.is_empty() or waiting.has(s.id) or not sims.has(s.home): continue
		var c: Sim = sims[s.home]; var a: Dictionary = s.again; if not c.storm() and c.stock >= a.spice and (a.water == 0 or c.water + c.barrels - a.water >= c.used) and c.money >= a.money: send(s.home, a.to, a, true)
## Convoys between a refuge and its city: hand them to the planet when they leave, load them in the city, and pass on what they call out.
var heard := {}; var loaded := {}; var t_convoy := 0.0
func _convoys(dt: float) -> void:
	t_convoy -= dt; var again := t_convoy <= 0.0; if again: t_convoy = 3.0 # a guest asks once more if the host has not taken it on
	for j in sims:
		if not mine(j) or not sims[j] is Refuge: continue
		for a: Dictionary in sims[j].abroad:
			if Convoy.known(rules, j, a.id) or not (decides() or again or not heard.has(a.id)): continue
			var o: Dictionary = a.duplicate(true); o.merge({do = "convoy", who = me, from = j, to = home()}); heard[a.id] = heard.get(a.id, 0)
			if decides(): rules.order(o)
			else: link.tell(o); link.soon[j] = true
	for c: Dictionary in rules.convoys:
		if c.who != me: continue
		if not heard.has(c.id): heard[c.id] = c.said.n # an opened world: what they said last time is old
		if c.said.n > heard[c.id]: heard[c.id] = c.said.n; _calls(c)
		if c.state != "there" or not sims.has(c.to) or sims[c.to].got < c.paid or loaded.has(c.id) and not (again and not decides()): continue
		if not loaded.has(c.id): var g: Dictionary = sims[c.to].can_supply(c.want); var o := g.duplicate(); o.merge({do = "supply", who = 0}); loaded[c.id] = g if sims[c.to].order(o) else {}; if link: link.soon[c.to] = true
		var back := {do = "turn", who = me, id = c.id, got = loaded[c.id]}
		if decides(): rules.order(back)
		else: link.tell(back)
	if rules.convoys.is_empty() and loaded.size(): loaded.clear()
func _calls(c: Dictionary) -> void:
	if c.state != "ask": tell(c.said.text, c.said.level, [], 25.0 if c.said.level else 14.0)
	elif pace > 1 and not keep_pace: set_pace(1) # the question itself stands on the screen (Trail)
## The first of this player's convoys that waits for a word, or an empty one.
func asking() -> Dictionary:
	for c in rules.convoys: if c.who == me and c.state == "ask": return c
	return {}
## The desert people who stand at this player's refuge and wait for a word, or nobody.
func callers() -> Refuge:
	for j in sims: if mine(j) and sims[j] is Refuge and sims[j].visit.get("state", -1) == Refuge.AT_IT: return sims[j]
	return null
func answer(id: int, how: String) -> void:
	var o := {do = "answer", who = me, id = id, how = how}
	if decides(): rules.order(o)
	else: link.tell(o)
## Ask the player of another city for something. They get a message with a button that sends it.
func ask(to: int, j: int, l: Dictionary) -> void:
	if link: link.tell({do = "ask", to = to, from = j, load = l}); tell("You asked %s for %s." % [player(rules.cities[to].who), goods(l)])
func asked(from: int, j: int, l: Dictionary) -> void:
	var text := "%s asks for %s." % [player(rules.cities[from].who), goods(l)]
	tell(text, 1, [["Send it", func() -> void: hush(text); var why := send(j, from, l); tell(why if why != "" else "Your freighter is loading %s for %s." % [goods(l), rules.cities[from].name], 1 if why != "" else 0)], ["Not now", func() -> void: hush(text)]], 90.0)

# ---- following the host ----
func take_rules(d: Dictionary) -> void:
	var was := {}; for s in rules.ships: was[s.id] = s
	if not rules.restore(d): return
	for s in rules.ships:
		var o: Dictionary = was.get(s.id, {}); if not o.is_empty() and o.busy == s.busy and o.back == s.back and o.b == s.b and absf(o.t - s.t) < 25.0: s.t = o.t # a small difference is smoothed out over time instead
		if waiting.has(s.id) and s.busy: waiting.erase(s.id)
	if leaving >= 0 and not rules.trek_of(me).is_empty(): leaving = -1
func take_tick(t: int, p: int) -> void:
	var d := t - rules.tick; if p != pace: pace = p; for j in sims: sims[j].speed = p
	if absi(d) > 40: rules.tick = t; for s in rules.ships + rules.treks + rules.convoys.filter(func(c): return c.state == "go"): if s.get("busy", true): s.t += d
	drift = clampf(d * 0.4, -3.0, 3.0) if absi(d) <= 40 else 0.0
