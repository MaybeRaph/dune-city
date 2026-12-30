class_name Link extends RefCounted
## The line between the players of a shared world. One hosts; the others connect to the host and hear about each other through it. Small dictionaries go back and
## forth over UDP (ENet). Nothing runs on a server and no account is needed. The host trusts a guest only about that guest's own city.
const PORT := 24545; const SHOUT := 24546     # the game, and the call that lets others on the same network find it
const PROTO := 7                              # goes up whenever two versions can no longer play together
static func version() -> String: return ProjectSettings.get_setting("application/config/version", "")
const LIVE := 0.2; const SUM := 1.0; const FULL := 25.0 # seconds between: commands while someone visits, a city's numbers, a whole city
const BIGGEST := 6 << 20
signal welcomed(found: bool)                  # guest: the world is here. found: this player already has a city in it
signal ended(why: String)                     # guest: it is over, in words for the player
signal door(code: String, why: String)        # host: how friends on the internet can come in, or why they can't
var peer := ENetMultiplayerPeer.new(); var host := false; var realm: Realm; var key := ""; var player_name := ""; var soon := {}; var open_ := false
var ids := {}                                 # host: connection -> player
var keys: Array = []                          # host: each player's secret, by which they get their own city back
var watched := {}                             # host: city -> players who look at it. Elsewhere: my cities someone looks at
var t_live := 0.0; var t_sum := 0.0; var t_full := 0.0; var t_tick := 0.0; var t_shout := 9.0; var rev := -1; var trying := 0.0; var up: UPNP; var up_task := -1; static var shut_task := -1; static var ask_task := -1; var way := ""; var shout: PacketPeerUDP; var port := PORT; var traffic := [0, 0]; var over := false

# ---- opening and closing ----
static func hosting(r: Realm, k: Array, loop := false, at := PORT) -> Link:
	var l := Link.new(); l.host = true; l.realm = r; l.keys = k; l.open_ = true; l.port = at
	if loop: l.peer.set_bind_ip("127.0.0.1") # tests: this computer only
	else: l.shout = PacketPeerUDP.new(); l.shout.set_broadcast_enabled(true); l.shout.set_dest_address("255.255.255.255", SHOUT)
	for p in 8: if l.peer.create_server(at + p * 2, 8) == OK: l.port = at + p * 2; r.link = l; l.rev = r.rules.rev; l._wire(); return l
	return null
static func joining(ip: String, at: int, name_: String, k: String) -> Link:
	var l := Link.new(); l.player_name = name_; l.key = k; if l.peer.create_client(ip, at) != OK: return null
	l.trying = 9.0; l._wire(); return l
func _wire() -> void: peer.peer_connected.connect(_came); peer.peer_disconnected.connect(_went)
func close(why := "") -> void:
	if over: return
	over = true
	if host: all({do = "bye", why = why}); _shut_door()
	elif realm:
		for j in realm.sims: if realm.mine(j): _full(j)
		_say(1, {do = "bye"})
	peer.poll(); if peer.host: peer.host.flush()
	var p := peer
	for id in (ids.keys() if host else [1] if p.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED else []):
		var e := p.get_peer(id)
		if e: e.peer_disconnect_later()
	for i in 40: # let the last words out, up to 0.6 s
		if p.host == null or p.host.get_peers().all(func(e): return e.get_state() == ENetPacketPeer.STATE_DISCONNECTED): break
		p.host.service(15)
	p.close(); if realm: realm.link = null
## Before the host saves and leaves: every guest's city as it is at this moment. Waits for them 0.8 s at most.
var owed := {}
func gather() -> void:
	if not host or over: return
	owed = {}; for j in realm.rules.cities.size(): if realm.rules.cities[j].who > 0 and realm.online(realm.rules.cities[j].who): owed[j] = true; to_player(realm.rules.cities[j].who, {do = "full", j = j})
	var end := Time.get_ticks_msec() + 800
	while not owed.is_empty() and Time.get_ticks_msec() < end: poll(0.0); OS.delay_msec(4)
func _came(id: int) -> void:
	var e := peer.get_peer(id); if e: e.set_timeout(32, 6000, 15000) # a computer that stops for a few seconds is not gone
	if not host and id == 1: trying = 9.0; _say(1, {do = "hello", proto = PROTO, version = version(), name = player_name, key = key})
func _went(id: int) -> void:
	if not host: _end("The connection to the host was lost." if realm else "Nobody answered. Check the code, and that your friend is hosting."); return
	if not ids.has(id): return
	var p: int = ids[id]; ids.erase(id); realm.here.erase(p); for j in watched: watched[j].erase(p)
	_watching(); all({do = "here", who = Array(realm.here)}); realm.tell("%s has left. Their city rests until they are back." % realm.player(p))
func _end(why: String) -> void:
	if over: return
	over = true; peer.close(); if realm: realm.link = null
	ended.emit(why)
## Ask the router to let friends in from the internet. Takes a few seconds, so it runs aside. Only when the player chose to.
func open_door() -> void:
	up = UPNP.new(); var u := up; var at := port; way = "asking"
	up_task = WorkerThreadPool.add_task(func() -> void:
		var code := ""; var why := "Your router didn't answer, so only friends on your own network can join. To play over the internet, forward UDP port %d to this computer in the router's settings." % at
		if u.discover(2500) == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() and u.get_gateway().is_valid_gateway():
			var ok := u.add_port_mapping(at, at, "dune-city", "UDP", 14400); if ok != UPNP.UPNP_RESULT_SUCCESS: ok = u.add_port_mapping(at, at, "dune-city", "UDP", 0)
			var ip := u.query_external_address()
			if ok != UPNP.UPNP_RESULT_SUCCESS: why = "Your router doesn't let games in by themselves. Forward UDP port %d to this computer in its settings, or play on one network." % at
			elif not public(ip): why = "Your internet provider shares one address between many homes, so friends can't reach you directly. Another friend could host, or use a private network app such as Tailscale."
			else: code = Link.code(ip, at); why = ""
		_door.call_deferred(code, why))
	ask_task = up_task
func _door(code_: String, why: String) -> void:
	way = code_ if code_ != "" else "shut"; WorkerThreadPool.wait_for_task_completion(up_task); up_task = -1; ask_task = -1
	if over: _shut_door()
	else: door.emit(code_, why)
func _shut_door() -> void: if up and way != "" and way != "asking" and way != "shut": var u := up; var at := port; way = "shut"; shut_task = WorkerThreadPool.add_task(func() -> void: u.delete_port_mapping(at, "UDP"))
static func public(ip: String) -> bool:
	var q := ip.split("."); if q.size() != 4: return false
	var a := int(q[0]); var b := int(q[1]); return not (a in [0, 10, 127] or a == 192 and b == 168 or a == 172 and b >= 16 and b < 32 or a == 100 and b >= 64 and b < 128 or a == 169 and b == 254 or a >= 224)
## This computer's address on its own network, for friends in the same home.
static func local() -> String:
	for ip in IP.get_local_addresses(): if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172.") and int(ip.split(".")[1]) in range(16, 32): return ip
	return "127.0.0.1"
# ---- join codes: an address and a port in ten letters, with a check so a slip is noticed ----
const LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
static func code(ip: String, at: int) -> String:
	var n := 0; for q in ip.split("."): n = n << 8 | int(q)
	n = n << 16 | at; n = n << 2 | _check(n); var t := ""; for i in 10: t = LETTERS[n & 31] + t; n >>= 5
	return t.left(5) + "-" + t.right(5)
static func _check(n: int) -> int:
	var c := 1
	while n: c = (c * 3 + (n & 255)) % 251; n >>= 8
	return c & 3
## A code or a plain address, as typed: [ip, port], or [] if it is neither.
static func address(t: String) -> Array:
	t = t.strip_edges(); var q := t.split(":"); if q[0].is_valid_ip_address(): return [q[0], int(q[1]) if q.size() == 2 and q[1].is_valid_int() else PORT]
	t = t.to_upper().replace("-", "").replace(" ", ""); if t.length() != 10: return []
	var n := 0
	for c in t:
		var i := LETTERS.find(c)
		if i < 0: return []
		n = n << 5 | i
	if n & 3 != _check(n >> 2): return []
	n >>= 2; var at := n & 65535; n >>= 16; return ["%d.%d.%d.%d" % [n >> 24 & 255, n >> 16 & 255, n >> 8 & 255, n & 255], at]

# ---- talking ----
func _say(id: int, m: Dictionary, sure := true) -> void:
	if over and not m.get("do", "") in ["bye", "city", "live"]: return
	var b := var_to_bytes(m); traffic[0] += b.size(); peer.set_target_peer(id); peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if sure else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE; peer.put_packet(b)
func all(m: Dictionary, but := -1, sure := true) -> void: for id in ids: if ids[id] != but: _say(id, m, sure)
func to_player(p: int, m: Dictionary) -> void: for id in ids: if ids[id] == p: _say(id, m)
## Whoever plays: to the host, or straight into the same handling when this is the host.
func tell(m: Dictionary) -> void:
	if host: _asked(0, m)
	else: _say(1, m)
static func pack(d: Dictionary) -> Dictionary: var b := var_to_bytes(d); return {size = b.size(), data = b.compress(FileAccess.COMPRESSION_ZSTD)}
static func unpack(m: Dictionary) -> Dictionary:
	if not m.get("data") is PackedByteArray or not m.get("size") is int or m.size <= 0 or m.size > BIGGEST * 6: return {}
	var v: Variant = bytes_to_var(m.data.decompress(m.size, FileAccess.COMPRESSION_ZSTD)); return v if v is Dictionary and v.has("houses") and v.has("tick") else {}
static func neat(t: String, long := 18) -> String:
	var out := ""; for c in t.strip_edges(): out += c if c.unicode_at(0) >= 32 else ""
	return out.left(long).strip_edges()
func poll(dt: float) -> void:
	if over: return
	peer.poll(); if over: return
	while peer.get_available_packet_count() > 0:
		var id := peer.get_packet_peer(); var b := peer.get_packet(); traffic[1] += b.size(); if b.size() > BIGGEST: continue
		var m: Variant = bytes_to_var(b); if not m is Dictionary or not m.get("do") is String: continue
		if not host: _told(m)
		elif ids.has(id) and m.do == "bye": _went(id)
		elif ids.has(id): _asked(ids[id], m)
		elif m.do == "hello": _hello(id, m)
		if over: return
	if trying > 0.0 and realm == null: trying -= dt; if trying <= 0.0: _end("Nobody answered. Check the code, and that your friend is hosting."); return
	if realm: _share(dt)
## The regular traffic: what my cities do, and for the host, the world.
func _share(dt: float) -> void:
	t_live += dt; t_sum += dt; t_full += dt; t_tick += dt
	if t_live >= LIVE: t_live = 0.0; for j in realm.sims: if realm.mine(j): _live(j)
	if t_sum >= SUM: t_sum = 0.0; for j in realm.sims: if realm.mine(j): _city({do = "sum", j = j, sum = realm.sum(j)})
	for j in soon.keys(): if realm.sims.has(j) and realm.mine(j): _full(j)
	soon.clear(); if t_full >= FULL: t_full = 0.0; for j in realm.sims: if realm.mine(j): _full(j)
	if not host: return
	if realm.rules.rev != rev: rev = realm.rules.rev; all({do = "world", rules = realm.rules.save()})
	if t_tick >= 0.5: t_tick = 0.0; all({do = "tick", tick = realm.rules.tick, pace = realm.pace, sky = realm.sky, long = realm.long}, -1, false)
	t_shout += dt
	if shout and t_shout >= 1.0: t_shout = 0.0; shout.put_packet(var_to_bytes({game = "dune-city", proto = PROTO, version = version(), name = realm.player(0), port = port, here = realm.here.size(), day = realm.rules.tick / Sim.DAY + 1}))
func _city(m: Dictionary) -> void: # something about my own city: the host passes it on, to visitors or to all
	if not host: _say(1, m)
	elif m.do == "live": for p in watched.get(m.j, []): to_player(p, m)
	else: all(m)
func _live(j: int) -> void:
	var s: Sim = realm.sims[j]; if watched.get(j, []).is_empty(): s.journal = null; return
	if s.journal == null: s.journal = []
	s.journal.append([s.tick, s.mark()]); _city({do = "live", j = j, upto = s.tick, orders = s.journal}); s.journal = []
func _full(j: int) -> void:
	if realm.sims[j].journal != null: _live(j)
	var m := pack(realm.sims[j].save()); m.do = "city"; m.j = j; _city(m)
func watch(j: int, on: bool) -> void: tell({do = "watch", j = j, on = on})
func _watching() -> void: # tell every player which of their cities someone looks at
	for j in watched:
		var who: int = realm.rules.cities[j].who; var n: Array = watched[j]
		if who > 0: to_player(who, {do = "watched", j = j, by = n})
	watched = watched.duplicate()

# ---- what the host hears ----
func _hello(id: int, m: Dictionary) -> void:
	var no := func(why: String) -> void: _say(id, {do = "no", why = why}); var e := peer.get_peer(id); if e: e.peer_disconnect_later()
	if m.get("proto") != PROTO or m.get("version") != version(): no.call("You have version %s of the game and your friend has %s. Both need the same one." % [neat(str(m.get("version", "?"))), version()]); return
	if not m.get("key") is String or m.key.length() < 8 or not m.get("name") is String: return
	var p := keys.find(m.key); var called := neat(m.name); if called == "": called = "Guest"
	if p >= 0 and p in realm.here: no.call("You are already in this world, in another window."); return
	if p < 0 and keys.size() >= Planet.PLAYERS: no.call("This world is full. It has room for %d players." % Planet.PLAYERS); return
	if p < 0: p = keys.size(); keys.append(m.key); realm.rules.players.append({name = called})
	realm.rules.players[p].name = called; realm.rules.rev += 1; ids[id] = p; realm.here.append(p); realm.here.sort(); var c := {}; var all_ := realm.cities()
	for j in all_: c[j] = pack(all_[j])
	rev = realm.rules.rev; var sums := {}; for j in realm.rules.cities.size(): if realm.rules.cities[j].who >= 0: sums[j] = realm.sum(j)
	_say(id, {do = "welcome", me = p, world = realm.rules.save(), name = realm.name, cities = c, sums = sums, pace = realm.pace, sky = realm.sky, long = realm.long, here = Array(realm.here)})
	all({do = "world", rules = realm.rules.save()}, p); all({do = "here", who = Array(realm.here), new = p}, p); realm.tell("%s has joined." % called); _watching()
## A player wants something, the host included (p = 0).
func _asked(p: int, m: Dictionary) -> void:
	var r := realm; var j: int = m.j if m.get("j") is int else -1; var real := j >= 0 and j < r.rules.cities.size(); var own: bool = real and r.rules.cities[j].who == p
	match m.do:
		"claim": # {j, name}: a piece of bare land for a player who has none
			if real and not Planet.deep(j) and r.rules.held(p).is_empty() and r.rules.claim(j, p, neat(str(m.get("name", "")), 22)): r.tell("%s has settled on %s." % [r.player(p), Planet.SITES[j].land])
			else: to_player(p, {do = "world", rules = r.rules.save()})
		"sum": if own and m.get("sum") is Dictionary: r.sums[j] = m.sum; all(m, p)
		"city":
			if not own: return
			var d := unpack(m); if d.is_empty(): return
			owed.erase(j); r.take(j, d); all(m, p)
		"live":
			if not own or not m.get("orders") is Array: return
			for q in watched.get(j, []):
				if q == 0: _hear(m)
				else: to_player(q, m)
		"watch":
			if not real: return
			var l: Array = watched.get_or_add(j, []); l.erase(p); if m.get("on", false): l.append(p)
			var who: int = r.rules.cities[j].who; if who == 0: if m.get("on", false) and r.sims.has(j): r.sims[j].journal = []; _full(j)
			if who > 0: to_player(who, {do = "watched", j = j, by = l}); if m.get("on", false): to_player(who, {do = "full", j = j})
		"lost":
			if real and r.rules.cities[j].who == 0: _full(j)
			elif real: to_player(r.rules.cities[j].who, {do = "full", j = j})
		"found": # {from, to}
			m.who = p; if r.rules.order(m) == 0: to_player(p, {do = "nofound", from = m.get("from", -1)})
			else: r.tell("%s has sent people into the deep desert." % r.player(p))
		"convoy", "answer", "turn": m.who = p; r.rules.order(m) # {id, ...}: people hauling goods between their refuge and their city
		"fly", "again":
			m.who = p; if m.get("load", {}) is Dictionary and r.rules.order(m) > 0: return
			if m.do == "fly" and m.get("ship") is int: to_player(p, {do = "stay", ship = m.ship}); to_player(p, {do = "world", rules = r.rules.save()})
		"pace": if m.get("to") is int: r.pace_is(clampi(m.to, 0, 3), p)
		"ask":
			var to: int = m.to if m.get("to") is int else -1; var from: int = m.from if m.get("from") is int else -1; if to < 0 or from < 0 or to > 3 or from > 3 or r.rules.cities[from].who != p or not m.get("load") is Dictionary: return
			var q: int = r.rules.cities[to].who; if q == 0: r.asked(from, to, m.load)
			elif q > 0: to_player(q, {do = "ask", from = from, to = to, load = m.load})
func _hear(m: Dictionary) -> void: if realm.follows.has(m.j) and realm.follows[m.j].fresh: realm.follows[m.j].orders.append_array(m.orders); realm.follows[m.j].upto = m.upto

# ---- what a guest hears ----
func _told(m: Dictionary) -> void:
	if realm == null and not m.do in ["welcome", "no", "bye"]: return
	match m.do:
		"no": _end(m.why)
		"bye": _end(m.why if m.get("why", "") != "" else "The host has closed the world. It is saved on their computer, and your city with it.")
		"welcome":
			realm = Realm.new(); realm.shared = true; realm.link = self; realm.name = m.name; realm.me = m.me; realm.rules = Planet.new(); realm.rules.waits = true; realm.rules.restore(m.world); realm.pace = m.pace; realm.sky = m.sky; realm.long = m.long; realm.here.assign(m.here); realm.sums = m.sums
			for j in m.cities: var d := unpack(m.cities[j]); if not d.is_empty(): realm.kept[j] = d
			trying = 0.0; welcomed.emit(realm.home() >= 0)
		"world": realm.take_rules(m.rules)
		"tick": realm.take_tick(m.tick, m.pace); realm.take_sky(m.sky, m.long)
		"pace": realm.pace_is(m.to, m.who)
		"here":
			for p in realm.here: if not p in m.who: realm.tell("%s has left. Their city rests until they are back." % realm.player(p)); for j in realm.follows: if realm.rules.cities[j].who == p: realm.follows[j].fresh = false
			realm.here.assign(m.who); if m.has("new"): realm.tell("%s has joined." % realm.player(m.new))
		"sum": realm.sums[m.j] = m.sum
		"city": var d := unpack(m); if not d.is_empty() and not realm.mine(m.j): realm.take(m.j, d)
		"live": _hear(m)
		"watched": watched[m.j] = m.by; if realm.sims.has(m.j) and m.by.is_empty(): realm.sims[m.j].journal = null
		"full":
			if not realm.sims.has(m.j) or not realm.mine(m.j): return
			_full(m.j)
			if watched.get(m.j, []).is_empty(): return
			if realm.sims[m.j].journal == null: realm.sims[m.j].journal = []
		"stay": realm.refused(m.ship)
		"nofound": realm.leaving = -1; realm.stayed_home(m.from); realm.tell("Your people could not leave: someone else is on the way there. Everything is back in your city.", 1)
		"ask": realm.asked(m.from, m.to, m.load)
