shader_type spatial;
render_mode diffuse_lambert, specular_disabled, ambient_light_disabled;
#include "arrakis.gdshaderinc"
uniform sampler2D h_near : filter_linear, repeat_disable; uniform sampler2D n_near : filter_linear_mipmap, repeat_disable;
uniform sampler2D h_far : filter_linear, repeat_disable; uniform sampler2D n_far : filter_linear_mipmap, repeat_disable;
uniform sampler2D rock_tex : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D sand_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform bool is_far = false; const float FAR = 24576.0;
uniform int damp_n = 0; uniform vec4 damp[8]; // dew hollows round a refuge: x, z, radius, how much is left
uniform float deep_land = 0.0; // 1 in the deep desert, where the rock is darker. The same colour is in planet.gdshader
uniform vec3 rock_a = vec3(0.36, 0.280, 0.215); uniform vec3 rock_b = vec3(0.57, 0.470, 0.380); uniform vec3 sand = vec3(0.62, 0.518, 0.428);
varying vec3 wp; varying vec3 wb; // wp: on the flat map, wb: bent onto the globe
// The player's city plan: six maps stacked in one picture, 448 cells wide: roads (0, street, avenue), zones (0 to 3), land that can be built on, distance to a road, roads joined to the landing pad, and what a well would catch (170: all of it).
uniform float show_water = 0.0;
uniform sampler2D plan : filter_linear, repeat_disable; uniform float live = 0.0; uniform float land_end = 1e6; // how far the city may build, in metres from the landing pad (Stages.CENTRE)
uniform float show_plan = 0.0; uniform vec4 pv_a = vec4(0.0); uniform vec4 pv_b = vec4(0.0); uniform vec4 pv_col = vec4(0.0); // pv: what a drag would do, as rectangles in cells
float cell_of(ivec2 c, int map){ c = clamp(c, ivec2(0), ivec2(447)); return floor(texelFetch(plan, c + ivec2(0, 448 * map), 0).r * 255.0 + 0.5); }
float box(vec2 p, vec2 b){ vec2 d = abs(p) - b; return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0); }
// Distance to the outline of a machine seen from above, for its shadow from afar.
float outline(vec2 q, vec4 way){
	vec2 p = vec2(q.x * way.x + q.y * way.y, q.y * way.x - q.x * way.y); vec2 a = abs(p);
	if (way.z < 0.5) return min(box(p, vec2(16.0, 7.5)) - 2.0, box(vec2(mod(a.x, 7.4) - 3.7, a.y - 13.0), vec2(1.1, 3.5)) + step(15.0, a.x) * 9.0);
	if (way.z < 1.5) return min(min(length(a - vec2(11.0, 17.4)) - 6.4, box(p, vec2(17.0, 5.0)) - 2.0), box(vec2(a.x - 11.0, a.y), vec2(3.0, 14.0)));
	return min(box(p + vec2(1.0, 0.0), vec2(7.0, 0.9)) - 0.6, box(vec2(a.x - 1.7 - a.y * 0.14, a.y), vec2(0.75, 14.0 * way.w)));
}
float edge(vec2 p){ vec2 a = abs(p); return smoothstep(1330.0, 1500.0, max(a.x, a.y)); }
// The open desert (scripts/desertview.gd): spice, their shadows from afar, and the sand a worm moves.
uniform int spice_n = 0; uniform vec4 spice[8]; uniform sampler2D loose_tex : filter_linear, repeat_disable; uniform sampler2D seam_tex : filter_linear, repeat_disable; uniform float spice_show = 0.0; uniform int cast_n = 0; uniform vec4 cast[12]; uniform vec4 cast_way[12]; // spice: x, z, radius, how far it has settled (0 to 1) and then how well its veins are known (1 to 2). The two pictures hold what is left in the sand, scattered and in veins. cast: x, z, reach, height. cast_way: which way it points (cos, sin), and what it is (0 harvester, 1 ship, 2 flyer), how far its wings are up
uniform int worm_n = 0; uniform vec4 worm[16]; uniform vec4 worm_box = vec4(0.0); uniform vec4 pit = vec4(0.0); // worm: x, z, height, half width. box: least and most x, z. pit: x, z, radius, depth
// Height of moved sand beside one piece of the worm's trail.
float ridge(vec2 p, int i){
	vec4 a = worm[i]; vec4 b = worm[i + 1]; vec2 ab = b.xy - a.xy; float t = clamp(dot(p - a.xy, ab) / max(dot(ab, ab), 0.01), 0.0, 1.0); vec2 hw = mix(a.zw, b.zw, t); vec2 o = p - a.xy - ab * t; float dd = dot(o, o) / (hw.y * hw.y); if (dd > 7.3) return 0.0;
	float d = sqrt(dd); return hw.x * (exp(-dd * 2.2) - 0.16 * exp(-(d - 1.5) * (d - 1.5) * 5.0));
}
float sag(vec2 p){ // the pit the worm leaves
	if (pit.w <= 0.0) return 0.0;
	vec2 o = p - pit.xy; if (dot(o, o) > pit.z * pit.z * 3.0) return 0.0;
	float d = length(o) / pit.z + (textureLod(noise_tex, p / 130.0, 2.0).g - 0.5) * 0.16; return pit.w * (0.11 * exp(-(d - 1.08) * (d - 1.08) * 40.0) - pow(clamp(1.0 - d, 0.0, 1.0), 1.25));
}
float lumps(vec2 p, float h){ return h > 0.02 || h < -0.02 ? h * (0.74 + 0.52 * textureLod(noise_tex, p / 210.0, 2.0).r) : h; }
float heave(vec2 p){ float h = 0.0; for (int i = 0; i + 1 < worm_n; i++) h = max(h, ridge(p, i)); return lumps(p, h) + sag(p); }
// Height and slope at once, for every pixel: look for the nearest piece of trail a single time, then measure the slope on that piece alone.
vec3 heave_slope(vec2 p){
	float h = 0.0; int k = -1; for (int i = 0; i + 1 < worm_n; i++){ float g = ridge(p, i); if (g > h || (k < 0 && g != 0.0)){ h = max(h, g); k = i; } }
	vec2 q = p - pit.xy; bool deep = pit.w > 0.0 && dot(q, q) < pit.z * pit.z * 3.0; if (k < 0 && !deep) return vec3(0.0);
	vec2 px = p + vec2(2.5, 0.0); vec2 pz = p + vec2(0.0, 2.5); vec3 r = vec3(0.0);
	if (k >= 0) r = vec3(lumps(p, h), lumps(px, max(0.0, ridge(px, k))), lumps(pz, max(0.0, ridge(pz, k))));
	if (deep) r += vec3(sag(p), sag(px), sag(pz));
	return vec3(r.x, (r.yz - r.x) / 2.5);
}
uniform float next_cell = 0.0; uniform float fold_end = 0.0; // grid of the next, coarser mesh and where it takes over
float land(vec2 p){ return mix(textureLod(h_near, p / NEAR + 0.5, 0.0).r, textureLod(h_far, p / FAR + 0.5, 0.0).r, edge(p)); }
void vertex(){
	vec3 node = MODEL_MATRIX[3].xyz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float skirt = VERTEX.y;
	float hf = textureLod(h_far, wp.xz / FAR + 0.5, 0.0).r;
	if (is_far) { vec2 a = abs(wp.xz); wp.y = hf - 60.0 * (1.0 - smoothstep(1440.0, 1500.0, max(a.x, a.y))); }
	else wp.y = mix(textureLod(h_near, wp.xz / NEAR + 0.5, 0.0).r, hf, edge(wp.xz)) + skirt;
	float k = folding(vec3(node.x, 240.0, node.z), fold_end);
	if (k > 0.0){ // slide onto the coarser mesh before it is swapped in
		vec2 g = wp.xz / next_cell; vec2 c = floor(g + 0.001) * next_cell; vec2 f = clamp(g - floor(g + 0.001), 0.0, 1.0);
		if (f.x + f.y > 0.01){
			float b = land(c + vec2(next_cell, 0.0)); float d = land(c + vec2(0.0, next_cell)); float h;
			if (f.x + f.y <= 1.0) { float a = land(c); h = a + f.x * (b - a) + f.y * (d - a); } else { float e = land(c + vec2(next_cell)); h = e + (1.0 - f.x) * (d - e) + (1.0 - f.y) * (b - e); }
			wp.y = mix(wp.y, h + skirt, k);
		}
	}
	if (worm_n > 0 && !is_far && wp.x > worm_box.x && wp.x < worm_box.z && wp.z > worm_box.y && wp.z < worm_box.w) wp.y += heave(wp.xz);
	wb = curve(wp); VERTEX = (inverse(MODEL_MATRIX) * vec4(wb, 1.0)).xyz; NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment(){
	vec2 gx = dFdx(wp.xz); vec2 gy = dFdy(wp.xz); float ed = is_far ? 1.0 : edge(wp.xz); vec4 nn = vec4(0.0);
	if (ed > 0.0) nn += ed * textureGrad(n_far, wp.xz / FAR + 0.5, gx / FAR, gy / FAR);
	if (ed < 1.0) nn += (1.0 - ed) * textureGrad(n_near, wp.xz / NEAR + 0.5, gx / NEAR, gy / NEAR);
	vec2 q = nn.xy * 2.0 - 1.0; vec3 n = normalize(vec3(q.x, sqrt(max(0.02, 1.0 - dot(q, q))), q.y));
	float dist = length(wp - CAMERA_POSITION_WORLD); float fresh = 0.0;
	if (worm_n > 0 && !is_far && wp.x > worm_box.x && wp.x < worm_box.z && wp.z > worm_box.y && wp.z < worm_box.w){ // moved sand has its own slopes
		vec3 hs = heave_slope(wp.xz); float h0 = hs.x; vec2 sl = hs.yz; if (h0 != 0.0 || sl != vec2(0.0)) n = normalize(n - vec3(sl.x, 0.0, sl.y) * 1.7); fresh = clamp(abs(h0) * 0.3, 0.0, 1.0);
	}
	vec4 m = texture(noise_tex, wp.xz / 700.0); vec4 m2 = texture(noise_tex, wp.xz / 83.0);
	float rock = clamp(nn.w * 1.2 + (m2.r - 0.5) * 0.5, 0.0, 1.0) ;
	float steep = 1.0 - smoothstep(0.72, 0.93, n.y + (m2.g - 0.5) * 0.25);
	rock = smoothstep(0.3, 0.6, rock * (0.35 + steep * 0.9) + (nn.z - 0.5) * 0.5);
	float sc = is_far ? 90.0 : 26.0;
	vec4 r = vec4(0.5); vec4 r2 = vec4(0.5); vec4 s = vec4(0.5); // read only the layers that show
	// Rock is projected from the two level axes. (Following the slope instead would shift the texture at every pixel and turn it to noise.)
	float side = smoothstep(0.38, 0.62, abs(n.x) / (abs(n.x) + abs(n.z) + 0.001)); vec3 push = vec3(0.0);
	if (rock > 0.01) {
		r = vec4(0.0); r2 = vec4(0.0); vec2 yy = vec2(dFdx(wp.y), dFdy(wp.y)) * 1.15; float near_k = 0.75 * exp(-dist / 1100.0);
		for (int k = 0; k < 2; k++){
			float w = k == 0 ? 1.0 - side : side; if (w < 0.01) continue;
			vec2 u = (k == 0 ? vec2(wp.x, wp.y * 1.15) : vec2(wp.z, wp.y * 1.15)) / sc; vec2 ux = vec2(k == 0 ? gx.x : gx.y, yy.x) / sc; vec2 uy = vec2(k == 0 ? gy.x : gy.y, yy.y) / sc;
			vec4 a = textureGrad(rock_tex, u, ux, uy); vec4 c2 = textureGrad(rock_tex, u / 5.3 + 0.3, ux / 5.3, uy / 5.3); r += a * w; r2 += c2 * w;
			vec2 d = (a.gb * 2.0 - 1.0) * near_k + (c2.gb * 2.0 - 1.0) * 0.9; push += w * (k == 0 ? vec3(d.x, d.y, 0.0) : vec3(0.0, d.y, d.x));
		}
	}
	if (rock < 0.99 && dist < 2500.0) s = textureGrad(sand_tex, wp.xz / 24.0, gx / 24.0, gy / 24.0); float fine = exp(-dist / 700.0);
	float lay = 0.0; if (rock > 0.01 && dist < 3000.0) { float y = wp.y / (is_far ? 34.0 : 6.5) + (m2.r - 0.5) * 0.7 + (m.b - 0.5) * 1.6; float f = fract(y); lay = (fract(sin(floor(y) * 91.7) * 437.5) - 0.5) * 0.55 - 0.40 * smoothstep(0.60, 0.95, f) + 0.12 * smoothstep(0.2, 0.0, f); } lay *= steep * 0.8 + 0.2;
	vec3 rc = mix(rock_a, rock_b, clamp(m.r * 0.6 + (r2.r - 0.45) * 1.6 + 0.1, 0.0, 1.0)) * mix(0.62, 1.30, r.r) * mix(0.66, 1.2, nn.z) * (1.0 + lay * exp(-dist / 1800.0));
	rc = mix(rc, rc * vec3(1.03, 0.95, 0.88), smoothstep(0.5, 0.8, m.g)); rc *= mix(vec3(1.0), vec3(0.62, 0.55, 0.50), deep_land * smoothstep(11000.0, 5000.0, length(wp.xz)));
	vec3 sc2 = sand * mix(0.84, 1.12, m.b) * mix(0.93, 1.07, m2.b) * mix(1.0, mix(0.7, 1.3, s.r), 0.15 + 0.5 * fine);
	float pan = smoothstep(0.45, 0.62, texture(noise_tex, wp.xz * vec2(1.0, 2.6) / 1500.0 + 0.4).a); sc2 *= mix(0.86, 1.06, pan); sc2 *= 1.0 - 0.10 * smoothstep(0.54, 0.57, texture(noise_tex, wp.xz * vec2(1.0, 3.0) / 420.0).g) ;
	float open_ = smoothstep(470.0, 700.0, wp.z); if (open_ > 0.0){ // out on the sand sea: deeper colour, no hard pans, fine wind ripples and paler crests
		vec3 dune = sand * vec3(0.80, 0.755, 0.70) * mix(0.93, 1.06, m.b) * mix(0.96, 1.04, m2.b) * mix(1.0, mix(0.74, 1.26, s.r), 0.2 + 0.6 * fine); dune *= 1.0 + 0.10 * smoothstep(-14.0, 4.0, wp.y); sc2 = mix(sc2, dune, open_);
	}
	vec2 cs = city_shade(wp + vec3(0.0, 0.05, 0.0), n);
#ifdef ULTRA
	vec3 more = vec3(0.0); float sun_rt = 1.0; float sees = cs.x; bool rt = traced(SCREEN_UV, wp, n, more, sees, sun_rt);
#endif
	 sc2 *= mix(1.0, 0.6, is_far ? 0.0 : 1.0 - cs.x);
	float glint = 0.0; float lode = 0.0; float dark = 1.0;
	if ((wp.z > 380.0 || deep_land > 0.5) && live > 0.5){
		vec4 st4 = texture(noise_tex, wp.xz * vec2(1.0, 2.7) / 310.0);
		for (int i = 0; i < spice_n; i++){ // rust-red dust lying on the sand in drifts, thickest in the middle
			vec2 o = (wp.xz - spice[i].xy) / spice[i].z; float d = length(o); if (d > 1.7) continue;
			float a = smoothstep(1.05, 0.10, d + (st4.g - 0.5) * 1.3 + (m2.r - 0.5) * 0.55) * spice[i].w; float vein = smoothstep(0.36, 0.66, st4.r * 0.6 + m2.g * 0.4); a *= 0.45 + 0.55 * vein;
			float know = clamp(spice[i].w - 1.0, 0.0, 1.0); vec2 at = (wp.xz + (vec2(st4.b, m2.g) - 0.5) * 11.0 + (s.r - 0.5) * 3.0 - vec2(-780.0, 500.0)) / vec2(1500.0, 1020.0); float left = deep_land > 0.5 ? 1.0 : smoothstep(0.03, 0.17, texture(loose_tex, at).r); float rich = texture(seam_tex, at).r; float seam = smoothstep(0.35, 3.0, rich * (0.62 + 0.9 * st4.r) + (s.r - 0.5) * 0.7) * mix(0.62, 1.0, smoothstep(0.40, 0.62, m2.g * 0.6 + st4.b * 0.4)) * know;
			float been = a * (1.0 - left); float rake = 0.5 + 0.5 * sin(dot(wp.xz, vec2(0.8, 0.6)) * 2.6 + m2.r * 9.0); sc2 *= 1.0 - been * (0.12 + 0.16 * rake * fine); // where a harvester has been: raked, and paler than the spice round it
			a *= left * mix(1.0, 0.50, know); sc2 = mix(sc2, vec3(0.47, 0.215, 0.085) * mix(0.80, 1.15, s.r) * mix(0.85, 1.1, m2.b), a * 0.74);
			sc2 = mix(sc2, mix(vec3(0.40, 0.185, 0.080), vec3(0.235, 0.088, 0.034), seam) * mix(0.72, 1.2, s.r) * mix(0.8, 1.15, m2.b), seam * 0.90); glint = max(glint, max(a, seam)); lode = max(lode, seam);
		}
		for (int i = 0; i < damp_n; i++){ // dew that never dries: dark sand with a cold sheen, and a pale rim of salt
			float d = length(wp.xz - damp[i].xy) / damp[i].z; if (d > 1.6) continue; float e = d + (st4.g - 0.5) * 0.8 + (m2.r - 0.5) * 0.5; float wet = smoothstep(0.85, 0.25, e) * damp[i].w; float salt = smoothstep(0.20, 0.0, abs(e - 0.95)) * damp[i].w;
			sc2 = mix(sc2, sc2 * vec3(0.30, 0.33, 0.36) * mix(0.8, 1.15, s.r), wet); sc2 = mix(sc2, vec3(0.60, 0.575, 0.53) * mix(0.8, 1.1, s.r), salt * 0.45);
		}
		if (sun_store > 0.0) for (int i = 0; i < cast_n; i++){ vec2 q = wp.xz + sun_dir.xz / max(sun_dir.y, 0.08) * (cast[i].w - wp.y) - cast[i].xy; if (dot(q, q) < cast[i].z * cast[i].z) dark = min(dark, 1.0 - sun_store * smoothstep(0.9, -0.7, outline(q, cast_way[i]))); }
		sc2 *= 1.0 - 0.34 * fresh;
	}
	ALBEDO = mix(sc2, rc, rock);
	vec3 glow = vec3(1.0, 0.36, 0.07) * lode * 0.07 * spice_show; float paved = 0.0;
	if (live > 0.5 && max(abs(wp.x), abs(wp.z)) < 890.0){
		vec2 g = (wp.xz / 1792.0 + 0.5) * 448.0; float rd = texture(plan, clamp(g, vec2(1.0), vec2(447.0)) / vec2(448.0, 2688.0)).r * 255.0;
		if (rd > 0.02){
			// Streets: pressed earth and stone slabs, sunk a little into the sand, which drifts back over the edges.
			float wob = (s.r - 0.5) * 0.5 * fine + (m2.a - 0.5) * 0.45; paved = smoothstep(0.42, 0.58, rd + wob * 0.6); float big = smoothstep(1.1, 1.6, rd);
			vec2 sl = wp.xz / mix(2.0, 3.2, big); sl.x += 0.5 * mod(floor(sl.y), 2.0); vec2 f = abs(fract(sl) - 0.5); float w = max(fwidth(sl.x) + fwidth(sl.y), 0.03); float joint = smoothstep(0.5 - w, 0.5, max(f.x, f.y)) * clamp(0.045 / w, 0.0, 1.0);
			float one = fract(sin(dot(floor(sl), vec2(12.99, 78.23))) * 437.58); vec3 st = mix(vec3(0.335, 0.272, 0.218), vec3(0.43, 0.355, 0.285), one * 0.55 * clamp(0.3 / w, 0.0, 1.0) + 0.45 * m2.b) * mix(0.86, 1.1, s.r); st *= 1.0 - 0.38 * joint;
			float drift = smoothstep(0.50, 0.72, m2.g + (s.r - 0.5) * 0.35 * fine + 0.25 * smoothstep(0.9, 0.5, rd)); st = mix(st, sc2, drift * 0.55); ALBEDO = mix(ALBEDO * mix(1.0, 0.86, smoothstep(0.02, 0.5, rd)), st, paved);
		}
		if (show_plan > 0.01){
			ivec2 c = ivec2(floor(g)); float z = cell_of(c, 1); vec2 f = fract(g); float px = clamp(fwidth(g.x) + fwidth(g.y), 0.02, 1.0);
			const vec3 tint[4] = vec3[4](vec3(0.0), vec3(0.16, 0.42, 0.47), vec3(0.46, 0.13, 0.05), vec3(0.66, 0.36, 0.055)); // homes, industry, trade
			if (cell_of(c, 0) > 0.5) { if (cell_of(c, 4) < 0.5) { ALBEDO = mix(ALBEDO, vec3(0.60, 0.05, 0.02), 0.62 * show_plan); glow = vec3(0.60, 0.05, 0.02) * 0.10 * show_plan; } } // a road that leads nowhere
			else if (z > 0.5) {
				float edge_ = 0.0; if (f.x < 0.22 && cell_of(c - ivec2(1, 0), 1) != z || f.x > 0.78 && cell_of(c + ivec2(1, 0), 1) != z || f.y < 0.22 && cell_of(c - ivec2(0, 1), 1) != z || f.y > 0.78 && cell_of(c + ivec2(0, 1), 1) != z) edge_ = 1.0;
				float reach = cell_of(c, 3) > 200.0 ? mix(0.30, 1.0, edge_) : 1.0; float line = smoothstep(0.5 - px, 0.5, max(abs(f.x - 0.5), abs(f.y - 0.5))) * clamp(0.2 / px, 0.0, 1.0); ALBEDO = mix(ALBEDO, tint[int(z)], (0.50 + 0.38 * edge_ - 0.18 * line) * show_plan * reach); glow = tint[int(z)] * (0.04 + 0.08 * edge_) * show_plan * reach;
			} else if (cell_of(c, 2) < 0.5) ALBEDO *= 1.0 - 0.38 * show_plan * step(0.5, fract((wp.x + wp.z) / 9.0)); // too steep, or open desert
			else { vec2 g4 = fract(g / 4.0); float p4 = px / 4.0; ALBEDO *= 1.0 - 0.16 * show_plan * smoothstep(0.5 - p4 * 1.5, 0.5, max(abs(g4.x - 0.5), abs(g4.y - 0.5))) * clamp(0.05 / p4, 0.0, 1.0); }
			float out_ = length(wp.xz - vec2(0.0, 44.0)) - land_end; float lw = max(fwidth(out_), 0.6); ALBEDO *= 1.0 - 0.42 * show_plan * smoothstep(-lw, lw, out_); float rim = 1.0 - smoothstep(0.8, 0.8 + lw * 1.4, abs(out_)); ALBEDO = mix(ALBEDO, vec3(0.90, 0.52, 0.22), 0.85 * rim * show_plan); glow += vec3(0.90, 0.45, 0.14) * 0.16 * rim * show_plan; // where the city's land ends
			for (int i = 0; i < 2; i++){ vec4 r = i == 0 ? pv_a : pv_b; if (pv_col.a > 0.0 && g.x > r.x && g.y > r.y && g.x < r.z && g.y < r.w){ float e = min(min(g.x - r.x, r.z - g.x), min(g.y - r.y, r.w - g.y)) < 0.3 ? 1.0 : 0.0; ALBEDO = mix(ALBEDO, pv_col.rgb, 0.45 + 0.45 * e); glow = pv_col.rgb * (0.08 + 0.16 * e); } }
		}
	}
	if (show_water > 0.01 && live > 0.5 && max(abs(wp.x), abs(wp.z)) < 880.0){ // while a well is being placed: from dry (rust) to damp (bright water)
		vec2 g = (wp.xz / 1792.0 + 0.5) * 448.0; float v = texture(plan, (clamp(g, vec2(1.0), vec2(447.0)) + vec2(0.0, 2240.0)) / vec2(448.0, 2688.0)).r * 1.5; ivec2 c = ivec2(floor(g)); float can = cell_of(c, 2);
		vec3 low = vec3(0.30, 0.085, 0.030); vec3 fair = vec3(0.115, 0.200, 0.205); vec3 good = vec3(0.10, 0.52, 0.62); vec3 hue = v < 1.0 ? mix(low, fair, smoothstep(0.35, 0.97, v)) : mix(fair, good, smoothstep(1.0, 1.42, v));
		float near_ = 1.0 - smoothstep(4.0, 14.0, cell_of(c, 3)); float line = fwidth(v * 8.0); float ring = smoothstep(line * 1.5 + 0.02, line * 0.4, abs(fract(v * 8.0) - 0.5)) * step(1.03, v) * clamp(0.35 / max(line, 0.001), 0.0, 1.0); // height lines in the damp
		float k = show_water * can * smoothstep(-2.0, 2.0, land_end - length(wp.xz - vec2(0.0, 44.0))) * (0.62 + 0.20 * near_); ALBEDO = mix(ALBEDO, hue * mix(0.85, 1.1, s.r), k); glow += hue * k * (0.05 + 0.20 * smoothstep(1.05, 1.45, v)) + good * ring * k * 0.22;
	}
	if (gust.x > 0.01 && dist < 2600.0 && !is_far){ // sand streaming low over the ground, streets and all
		mat2 turn = mat2(vec2(WIND.x, -WIND.y), vec2(WIND.y, WIND.x)); vec2 a = turn * wp.xz; vec2 ax = turn * gx; vec2 ay = turn * gy; vec2 z1 = vec2(310.0, 30.0); vec2 z2 = vec2(120.0, 9.0); vec2 run = vec2(gust.y, 0.0); a.y += 5.0 * sin(a.x / 90.0 + wp.z * 0.01);
		float st = textureGrad(noise_tex, (a - run) / z1, ax / z1, ay / z1).r * 0.60 + textureGrad(noise_tex, (a - run * 1.35) / z2, ax / z2, ay / z2).g * 0.40; st = smoothstep(0.47, 0.70, st) * gust.x * (1.0 - 0.75 * rock) * smoothstep(2600.0, 1300.0, dist) * mix(0.45, 1.0, cs.x);
		ALBEDO = mix(ALBEDO, sand * vec3(1.12, 1.08, 1.0), st * 0.58);
	}
	vec2 d2 = (s.gb * 2.0 - 1.0) * fine * 0.9;
	vec3 N = normalize(n + push * rock + vec3(d2.x, 0.0, d2.y) * (1.0 - rock) * (1.0 - 0.7 * paved));
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
	float vis = mix(0.55, 1.0, nn.z * 1.4 > 1.0 ? 1.0 : nn.z * 1.4) * (is_far ? 1.0 : cs.x);
	ROUGHNESS = 1.0; 
#ifdef ULTRA
	if (rt) vis *= sees / max(cs.x, 0.05); EMISSION = ALBEDO * (ambient(N, min(vis, 1.0)) + more - (rt ? guessed(N, min(vis, 1.0)) : vec3(0.0))) + glow;
#else
	EMISSION = ALBEDO * ambient(N, vis) + glow;
#endif
	 vec2 fin = finish(SCREEN_UV, TIME, VIEWPORT_SIZE.x / VIEWPORT_SIZE.y); EMISSION = grain_soft(EMISSION, fin); 
	if (glint > 0.05 && dist < 900.0){ vec2 c = wp.xz * 2.2; float r = fract(sin(dot(floor(c), vec2(12.99, 78.23))) * 43758.5); vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float tw = fract(r * 91.0 + dot(v, vec3(9.0, 7.0, 11.0))); EMISSION += vec3(1.0, 0.62, 0.30) * glint * step(0.955, r) * smoothstep(0.90, 1.0, tw) * smoothstep(0.5, 0.15, length(fract(c) - 0.5)) * smoothstep(900.0, 250.0, dist) * 0.55 * (1.0 - 0.8 * haze_k.w); }
	
#ifdef ULTRA
	ALBEDO = grain_sun(ALBEDO, fin) * (rt ? sun_rt : sun_seen(wp, n)) * dark;
#else
	ALBEDO = grain_sun(ALBEDO, fin) * sun_seen(wp, n) * dark;
#endif
	FOG = in_air(haze(wb, CAMERA_POSITION_WORLD), wb); FOG.rgb = grain_soft(FOG.rgb, fin);
}
