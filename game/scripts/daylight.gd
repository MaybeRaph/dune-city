class_name Daylight
## The sky over the city at any hour: which light, from where. The day runs through the looks tuned by hand (LOOKS) and is exactly each of them at its hour.
## Hours are 0 to 1 from midnight. The sun is up from 0.20 to 0.79, so about nine minutes of a day of fifteen.
const LOOKS := {
	"day": {el=40.0, az=293.0, sun=Color(1.0, 0.955, 0.875), e=1.62, fill=Vector3(0.088, 0.078, 0.068), bounce=Vector3(0.080, 0.063, 0.048), haze=Vector3(0.44, 0.415, 0.365), far=Vector3(0.70, 0.68, 0.615), k=Vector4(0.00030, 190.0, 0, 0), top=Vector3(0.74, 0.735, 0.68), hor=Vector3(0.84, 0.82, 0.755), disc=0.0, dust=0.26, tint=Vector3(0.62, 0.51, 0.40), gi=0.55, gt=0.40, plume=1.0, lut="day"},
	"low": {el=11.0, az=256.0, sun=Color(1.0, 0.72, 0.47), e=1.75, fill=Vector3(0.082, 0.071, 0.065), bounce=Vector3(0.050, 0.034, 0.023), haze=Vector3(0.25, 0.172, 0.122), far=Vector3(0.50, 0.345, 0.240), k=Vector4(0.00042, 150.0, 0, 0), top=Vector3(0.36, 0.27, 0.21), hor=Vector3(0.60, 0.42, 0.29), disc=5.0, dust=0.34, tint=Vector3(0.48, 0.30, 0.18), gi=1.1, gt=0.28, plume=0.62, lut="low"},
	"dust": {el=36.0, az=232.0, sun=Color(1.0, 0.72, 0.46), e=0.75, fill=Vector3(0.075, 0.052, 0.036), bounce=Vector3(0.035, 0.023, 0.015), haze=Vector3(0.165, 0.094, 0.052), far=Vector3(0.215, 0.125, 0.070), k=Vector4(0.00062, 260.0, 0, 0.25), top=Vector3(0.20, 0.115, 0.063), hor=Vector3(0.215, 0.125, 0.07), disc=0.0, dust=0.75, tint=Vector3(0.20, 0.115, 0.06), gi=0.8, gt=0.40, plume=1.0, lut="dust"},
	"night": {el=38.0, az=140.0, sun=Color(0.70, 0.86, 0.90), e=0.17, fill=Vector3(0.019, 0.025, 0.026), bounce=Vector3(0.004, 0.0045, 0.004), haze=Vector3(0.020, 0.027, 0.027), far=Vector3(0.034, 0.045, 0.043), k=Vector4(0.0003, 170.0, 0, 1.0), top=Vector3(0.010, 0.014, 0.015), hor=Vector3(0.042, 0.055, 0.052), disc=0.0, dust=0.2, tint=Vector3(0.035, 0.045, 0.043), gi=1.7, gt=0.40, plume=1.0, lut="night"},
	# between them, only ever passed through
	"dawn": {el=4.0, az=366.0, sun=Color(1.0, 0.76, 0.56), e=0.0, fill=Vector3(0.150, 0.158, 0.164), bounce=Vector3(0.036, 0.034, 0.032), haze=Vector3(0.060, 0.062, 0.065), far=Vector3(0.125, 0.115, 0.108), k=Vector4(0.00036, 160.0, 0, 0.55), top=Vector3(0.050, 0.057, 0.064), hor=Vector3(0.185, 0.150, 0.128), disc=0.0, dust=0.25, tint=Vector3(0.10, 0.093, 0.087), gi=1.4, gt=0.36, plume=0.8, lut="night"},
	"morning": {el=12.0, az=356.0, sun=Color(1.0, 0.80, 0.60), e=1.60, fill=Vector3(0.080, 0.076, 0.072), bounce=Vector3(0.052, 0.039, 0.028), haze=Vector3(0.27, 0.215, 0.168), far=Vector3(0.53, 0.43, 0.33), k=Vector4(0.00045, 140.0, 0, 0), top=Vector3(0.42, 0.37, 0.315), hor=Vector3(0.63, 0.51, 0.39), disc=4.0, dust=0.34, tint=Vector3(0.50, 0.365, 0.25), gi=0.95, gt=0.30, plume=0.7, lut="low"},
	"dusk": {el=4.0, az=247.0, sun=Color(1.0, 0.60, 0.34), e=0.0, fill=Vector3(0.310, 0.215, 0.175), bounce=Vector3(0.074, 0.048, 0.035), haze=Vector3(0.092, 0.057, 0.044), far=Vector3(0.215, 0.125, 0.083), k=Vector4(0.0004, 155.0, 0, 0.75), top=Vector3(0.066, 0.050, 0.049), hor=Vector3(0.27, 0.148, 0.093), disc=0.0, dust=0.30, tint=Vector3(0.14, 0.086, 0.060), gi=1.4, gt=0.32, plume=0.7, lut="low"},
}
## [hour, look]
const HOURS := [[0.0, "night"], [0.135, "night"], [0.193, "dawn"], [0.255, "morning"], [0.36, "day"], [0.60, "day"], [0.73, "low"], [0.765, "low"], [0.805, "dusk"], [0.885, "night"], [1.0, "night"]]
## [hour, height, side] in degrees, as Godot turns a light
const SUN := [[0.17, 2.0, 370.0], [0.20, 5.0, 366.0], [0.26, 12.0, 356.0], [0.36, 31.0, 338.0], [0.46, 44.0, 316.0], [0.56, 40.0, 293.0], [0.66, 25.0, 273.0], [0.74, 11.0, 256.0], [0.79, 5.0, 247.0], [0.84, 2.0, 238.0]]
const MOON := [[-0.21, 15.0, 98.0], [-0.17, 20.0, 106.0], [-0.08, 31.0, 122.0], [0.0, 38.0, 140.0], [0.08, 30.0, 158.0], [0.16, 20.0, 172.0], [0.20, 15.0, 178.0]]
const UP := 0.187; const DOWN := 0.807 # where the light changes hands between moon and sun. Both are out then
static func toward(el: float, az: float) -> Vector3: return Basis.from_euler(Vector3(deg_to_rad(-el), deg_to_rad(az), 0.0)).z
static func _along(way: Array, t: float) -> Vector2:
	var i := 0; while i < way.size() - 2 and way[i + 1][0] < t: i += 1
	var a: Array = way[i]; var b: Array = way[i + 1]; var p: Array = way[maxi(i - 1, 0)]; var n: Array = way[mini(i + 2, way.size() - 1)]; var h: float = b[0] - a[0]; var x := clampf((t - a[0]) / h, 0.0, 1.0); var out := Vector2.ZERO
	for q in 2: # a smooth curve through the points
		var va: float = a[q + 1]; var vb: float = b[q + 1]; var ma: float = (vb - p[q + 1]) / maxf(b[0] - p[0], 0.001) * h; var mb: float = (n[q + 1] - va) / maxf(n[0] - a[0], 0.001) * h
		out[q] = (2 * x * x * x - 3 * x * x + 1) * va + (x * x * x - 2 * x * x + x) * ma + (3 * x * x - 2 * x * x * x) * vb + (x * x * x - x * x) * mb
	return out
static func sunlit(t: float) -> bool: return t > UP and t < DOWN
## The way to the sun, or at night the moon.
static func light(t: float) -> Vector3:
	t = fposmod(t, 1.0); var v := _along(SUN, t) if sunlit(t) else _along(MOON, t if t < 0.5 else t - 1.0); return toward(v.x, v.y)
static func mix(a: Dictionary, b: Dictionary, f: float) -> Dictionary:
	var out := {}; for q in a: if q != "lut": out[q] = lerp(a[q], b[q], f)
	return out
static func at(t: float) -> Dictionary:
	t = fposmod(t, 1.0); var i := 0; while HOURS[i + 1][0] < t: i += 1
	var a: Dictionary = LOOKS[HOURS[i][1]]; var b: Dictionary = LOOKS[HOURS[i + 1][1]]; var f := smoothstep(HOURS[i][0], HOURS[i + 1][0], t); var p := mix(a, b, f); p.luts = [a.lut, b.lut, f if a.lut != b.lut else 0.0, 0.0]
	if sunlit(t): # only the sun or the moon shines, never a mixture of both
		p.sun = LOOKS.dawn.sun.lerp(LOOKS.morning.sun, smoothstep(0.193, 0.255, t)) if t < 0.255 else LOOKS.low.sun.lerp(LOOKS.dusk.sun, smoothstep(0.765, 0.80, t)) if t > 0.765 else p.sun
		p.e = LOOKS.morning.e * smoothstep(0.195, 0.24, t) if t < 0.255 else LOOKS.low.e * smoothstep(0.80, 0.768, t) if t > 0.765 else p.e
	else: p.sun = LOOKS.night.sun; p.e = LOOKS.night.e * (smoothstep(0.183, 0.145, t) if t < 0.5 else smoothstep(0.808, 0.835, t)) * clampf(0.616 / maxf(light(t).y, 0.1), 1.0, 2.2) * (1.0 + 0.7 * exp(-pow((t - 0.862) / 0.02, 2.0))) # a low moon lights level ground less; made up for here, so evenings stay playable
	return p
static func held(n: String) -> Dictionary: var p: Dictionary = LOOKS[n].duplicate(); p.luts = [p.lut, p.lut, 0.0, 0.0]; p.erase("lut"); return p
## Dry wind and sandstorm, 0 to 1 each, over any hour.
static func weather(p: Dictionary, wind: float, storm: float) -> Dictionary:
	if wind <= 0.0 and storm <= 0.0: return p
	var bright := clampf(p.fill.y / 0.072, 0.0, 1.0); p = p.duplicate()
	if wind > 0.0: # bleached and hot: paler air, more of it, a harder sun
		p.haze = p.haze.lerp(p.haze * Vector3(1.16, 1.06, 0.88), wind); p.far = p.far.lerp(p.far * Vector3(1.10, 1.02, 0.86), wind); p.hor = p.hor.lerp(p.hor * Vector3(1.06, 0.99, 0.86), wind); p.top = p.top.lerp(p.top * Vector3(1.10, 1.0, 0.84), wind); p.k.x *= 1.0 + 0.7 * wind; p.dust += 0.40 * wind; p.e *= 1.0 + 0.05 * wind; p.gi += 0.12 * wind
	if storm > 0.0:
		var d: Dictionary = LOOKS.dust; var lit := maxf(bright, 0.95); var lamps: float = maxf(p.k.w, 0.7); var full := {}
		for q in ["fill", "bounce", "haze", "far", "top", "hor", "tint"]: full[q] = d[q] * lit
		for q in full: p[q] = p[q].lerp(full[q], storm)
		p.sun = p.sun.lerp(d.sun, storm * bright); p.e = lerpf(p.e, p.e * lerpf(1.0, 0.36, bright), storm); p.disc = lerpf(p.disc, 0.0, storm); p.dust = lerpf(p.dust, 1.0, storm); p.gi = lerpf(p.gi, d.gi, storm * bright); p.plume = lerpf(p.plume, 1.0, storm); p.k = p.k.lerp(Vector4(d.k.x, d.k.y, 0.0, lamps), storm)
		p.luts = [p.luts[0], p.luts[1], p.luts[2], storm * bright] # the last one: how much of the dust grade goes over it
	return p
static func name(t: float) -> String: return "night" if t < 0.165 or t > 0.845 else "dawn" if t < 0.215 else "day" if t < 0.665 else "low" if t < 0.79 else "dusk"
