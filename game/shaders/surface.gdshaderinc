#include "arrakis.gdshaderinc"
// Three strengths, one for each group of distances (cityview.gd): FINE 2 has everything, 1 (from 260 m) draws the fine slots flat and drops the grain, 0 has no fine
// carving at all. What a weaker one lacks has faded out by the distance where it takes over.
#ifdef MACHINE
#define FINE 2
#endif
// All buildings. See art/kit.py for what the vertex data means: every face knows its own size, so edges wear and openings have real depth.
uniform sampler2DArray wall_tex : filter_linear_mipmap_anisotropic, repeat_enable; // 0 blocks, 1 cast walls
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 stone_a = vec3(0.40, 0.322, 0.256); uniform vec3 stone_b = vec3(0.63, 0.535, 0.448); uniform vec3 sand = vec3(0.62, 0.518, 0.428);
#ifdef MACHINE
instance uniform vec4 unit = vec4(0.5, 0.0, 0.0, 0.0); // its look, where it folds into the next version, how far it has walked, how hard it is walking
varying vec3 tp; // textures are fixed to the machine, not to the ground it crosses
#else
#define tp wp
#endif
varying vec3 wp; varying vec4 air; varying vec3 wn; varying flat float rnd; varying float big; varying flat float rims; varying flat vec3 mid;
// A straight cut in the stone: how dark at distance d from its middle, w half its width. It thins out instead of flickering once it is smaller than a pixel.
float cut(float d, float w, float px){ return (1.0 - smoothstep(w - px * 0.5, w + px * 0.7, abs(d))) * clamp(w * 1.6 / px, 0.0, 1.0); }
float hash(vec2 p){ return fract(sin(dot(p, vec2(12.99, 78.23))) * 437.58); }
#ifdef MACHINE
void vertex(){ VERTEX += CUSTOM0.xyz * folding(MODEL_MATRIX[3].xyz, unit.y); tp = VERTEX;
	float leg = smoothstep(9.0, 15.5, abs(VERTEX.z)) * unit.w; if (leg > 0.0){ float ph = unit.z * 1.15 + floor((VERTEX.x + 16.6) / 7.6) * 2.2 + step(0.0, VERTEX.z) * 3.14; float lift = max(sin(ph), 0.0); VERTEX += vec3(cos(ph) * 1.5, lift * 1.7 * smoothstep(12.0, 0.0, VERTEX.y), 0.0) * leg; } // eight legs, out of step
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); rnd = unit.x; big = 0.5; rims = CUSTOM0.w + 0.01; air = haze(wp, CAMERA_POSITION_WORLD); }
#else
void vertex(){ VERTEX += CUSTOM0.xyz * folding(vec3(INSTANCE_CUSTOM.y, 20.0, INSTANCE_CUSTOM.z), INSTANCE_CUSTOM.w); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); rnd = INSTANCE_CUSTOM.x; mid = MODEL_MATRIX[3].xyz; rims = CUSTOM0.w + 0.01 + 0.98 * (UV2.x > 5.0 && 1.0 - UV2.y > 4.2 && COLOR.a > 0.9 && COLOR.r < 0.2 && COLOR.b < 0.01 && NORMAL.y < 0.8 ? hash(floor(vec2(UV2.x, 1.0 - UV2.y) * 3.0) + floor(COLOR.g * 9.0)) : 0.99); /* whole part: what the edges do, fraction: which fine carving */ big = fract(sin(dot(floor(MODEL_MATRIX[3].xz / 90.0), vec2(12.99, 78.23))) * 437.58); air = haze(wp, CAMERA_POSITION_WORLD); }
#endif
void fragment(){
	vec3 n = normalize(wn); bool top = n.y > 0.8;
	vec3 t = top ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x) + vec3(0.0001, 0.0, 0.0)); vec3 b = cross(n, t);
	vec2 P = vec2(UV.x, 1.0 - UV.y); vec2 S = vec2(UV2.x, 1.0 - UV2.y);
	vec2 uv = vec2(dot(wp, t), top ? -wp.z : wp.y / max(length(n.xz), 0.4)) / 12.0 + vec2(rnd * 7.0, 0.0);
#ifdef MACHINE
	uv = P / 12.0 + vec2(rnd * 7.0 + COLOR.g * 9.0, COLOR.g * 5.0);
#endif
	if (S.x < 0.01 && COLOR.a > 0.6 && COLOR.a < 0.9) uv = P / 12.0 + vec2(rnd * 7.0, 0.0); // round metal: along the skin, not across the world
	float px = dot(fwidth(uv), vec2(6.0)); // metres per pixel
	float kind = fract(rnd * 5.3 + COLOR.g * 0.6); vec4 s = texture(wall_tex, vec3(uv, kind < 0.42 ? 0.0 : 1.0));
	vec4 m2 = texture(noise_tex, tp.xz / 53.0 + tp.y / 47.0); vec3 sh = city_shade3(wp, n); 
#ifdef ULTRA
	vec3 more = vec3(0.0); float sun_rt = 1.0; bool rt = traced(SCREEN_UV, wp, n, more, sh.x, sun_rt);
#endif
	float high = sh.z; vec3 N = n; float vis = sh.x; vec3 c; float lamp = 0.0;
	float tone = clamp(COLOR.g * 0.75 + rnd * 0.75 - 0.25 + (big - 0.5) * 0.35 + (m2.a - 0.5) * 0.5, 0.0, 1.0); c = mix(stone_a, stone_b, tone);
	c = mix(c, c * vec3(1.02, 0.945, 0.875), smoothstep(0.55, 0.80, m2.g)); c = mix(c, c * vec3(0.90, 0.965, 1.0), smoothstep(0.54, 0.76, m2.b)); // faint red and cool stains
	float D = COLOR.b * 4.0; float veil = 0.0; float far_y = S.y - P.y; float band = 0.0;
#ifdef MACHINE
	// Riveted plates, no two set quite alike; a few of them are grilles.
	float row = floor(P.y / 2.3); float len = mix(4.2, 9.5, hash(vec2(row, COLOR.g * 40.0))); float px0 = P.x / len + hash(vec2(row + 7.0, COLOR.g * 20.0)); vec2 pid = vec2(floor(px0), row); float one = hash(pid + COLOR.g * 40.0); vec2 plate = vec2(len, 2.3); vec2 pq = vec2(fract(px0) * len, P.y - row * 2.3); // long plates, no two alike; a few of them are grilles
	if (COLOR.a > 0.6 && COLOR.a < 0.9 && D < 0.04 && one > 0.72 && S.x > 3.0 && S.y > 2.0 && COLOR.r < 0.2){
		vec2 g = pq - vec2(0.6, 0.45); vec2 gs = vec2(floor((len - 1.2) / 0.4) * 0.4, 1.4); vec2 lo = P - pq;
		if (all(greaterThan(g, vec2(0.0))) && all(lessThan(g, gs)) && all(greaterThan(lo, vec2(-0.1))) && all(lessThan(lo + plate, S + 0.1))){ float c1 = floor(g.x / 0.4); vec2 q1 = vec2(g.x - c1 * 0.4, g.y); band = smoothstep(0.10, 0.22, px); if (q1.x < 0.24 && band < 1.0){ P = q1; S = vec2(0.24, gs.y); D = 0.4; veil = band; } }
	}
#else
	// Fine carving that costs no triangles. Most big faces stay plain, as in the films; some carry a row of small slots under the crown, a pair of long cuts, or upright joints.
	float carve = 0.0; float carve_n = 0.0;
#if FINE > 0
	float pick = (fract(rims) - 0.01) / 0.98; float thin = 1.0 - smoothstep(0.12, 0.18, px);
	if (pick < 0.80){
		if (pick < 0.42){
			float hgt = clamp(S.y * 0.07, 0.55, 1.5); float y1 = far_y - hgt * 0.75;
			if (S.x > S.y * 0.95 && y1 > 0.0 && y1 < hgt){
				float gap = hgt * 0.62; float x1 = dot(wp - mid, t) + 400.0 * gap; float c1 = floor(x1 / gap); float cx = P.x + (c1 + 0.25) * gap - x1;
				if (cx > gap * 1.6 && cx < S.x - gap * 1.6){
					vec2 q1 = vec2(x1 - c1 * gap, hgt - y1); band = smoothstep(0.03, 0.07, px); // from here on only drawn: dark strokes that melt into an even tint
#if FINE > 1
					if (q1.x < gap * 0.5 && band < 1.0){ P = q1; S = vec2(gap * 0.5, hgt); D = hgt * 0.7; veil = band; }
#endif
					float soft = clamp(1.0 - (abs(q1.x - gap * 0.25) - gap * 0.25) / px, 0.0, 1.0); band *= mix(1.9 * soft, 0.95, smoothstep(0.35, 0.9, px / gap)) * thin;
				}
			}
		} else if (pick < 0.60){ float y0 = far_y - S.y * 0.12; float w1 = clamp(S.y * 0.006, 0.05, 0.16); float a1 = cut(y0, w1, px); float a2 = cut(y0 - w1 * 6.0, w1, px); carve = max(a1, a2) * thin; carve_n = clamp(-(a1 > a2 ? y0 : y0 - w1 * 6.0) / w1, -1.0, 1.0) * carve; }
		else carve = cut((fract(dot(wp - mid, t) / 5.2) - 0.5) * 5.2, 0.055, px) * thin * step(0.6, min(P.x, S.x - P.x)) * step(S.y * 0.06, far_y);
	}
#endif
#endif
	if (D > 0.04){
		// An opening: follow the line of sight into a box of this depth, and let the sun reach only what it really would.
		vec3 v = normalize(wp - CAMERA_POSITION_WORLD); vec3 l = vec3(dot(v, t), dot(v, b), min(dot(v, n), -0.02)); vec2 lim = (mix(vec2(0.0), S, step(0.0, l.xy)) - P) / (l.xy + vec2(0.00001) * sign(l.xy + 0.00001));
		float far = D / -l.z; float h = min(far, min(lim.x, lim.y)); vec2 q = P + l.xy * h; float z = -l.z * h; bool back = far <= min(lim.x, lim.y);
		N = back ? n : lim.x < lim.y ? -t * sign(l.x) : -b * sign(l.y);
		vec3 sl = vec3(dot(sun_dir, t), dot(sun_dir, b), dot(sun_dir, n)); vec2 ex = q + sl.xy * z / max(sl.z, 0.02); float lit = sl.z > 0.0 && all(greaterThan(ex, vec2(0.0))) && all(lessThan(ex, S)) ? 1.0 : 0.0;
		float deep = clamp(z / D, 0.0, 1.0); vis *= mix(0.55, 0.05, sqrt(deep)); c *= 0.95;
#ifdef MACHINE
		c *= 0.30; // dark inside
#endif
		if (haze_k.w > 0.0){ vec3 id = 
#ifdef MACHINE
 floor(vec3(dot(tp, vec3(1.0)) / 3.1, tp.y / 6.0, tp.z / 5.0))
#else
 floor(vec3(dot(wp, t) / 3.1, wp.y / 6.0, dot(wp, n) / 5.0))
#endif
; float r = fract(sin(dot(id, vec3(12.99, 78.23, 37.72))) * 43758.5); lamp = step(COLOR.r < 0.98 ? 0.22 : 0.80, r) * (0.35 + 1.1 * fract(r * 37.0)) * haze_k.w * (back ? 1.0 : 0.45); }
		if (back) { c *= 0.10; vis *= 0.5; }
		if (COLOR.b < 0.01) lamp *= 0.35;
		ALBEDO = c * lit; EMISSION = c * ambient(N, vis) * mix(1.0, 0.25, deep) + vec3(1.0, 0.50, 0.17) * lamp;
		if (veil > 0.0){ // too small to follow from here: settle on what a row of slots looks like from afar
			vec3 flat_c = mix(stone_a, stone_b, tone) * 0.26; ALBEDO = mix(ALBEDO, flat_c, veil); EMISSION = mix(EMISSION, flat_c * ambient(n, sh.x * 0.8), veil); N = normalize(mix(N, n, veil)); }
	} else {
		float drift = 0.0;
		if (COLOR.a > 0.9){
			c *= mix(0.60, 1.30, s.r) * mix(0.84, 1.12, m2.r);
			vec2 far = S - P; vec4 dig = floor(mod(floor(rims) / vec4(1.0, 3.0, 9.0, 27.0), 3.0)); vec4 ed = S.x > 0.0 ? vec4(P.y, far.x, far.y, P.x) : vec4(99.0); // edges low, right, high, left
			vec4 hf = vec4(0.5);
#if FINE > 1
			float near = smoothstep(0.055, 0.025, px); if (near > 0.0) hf = textureLod(noise_tex, uv * 6.1, log2(px * 130.0));
#else
			const float near = 0.0;
#endif
			 float w = 0.07 + 0.09 * m2.b + 0.10 * smoothstep(0.60, 0.95, hf.r); float ww = max(w, px); float keep = clamp(w / px, 0.0, 1.0); // now and then a bigger chip is missing
			vec4 wr = smoothstep(vec4(ww), vec4(-ww * 0.25), ed) * keep * step(dig, vec4(0.5)); vec2 wear = vec2(max(wr.y, wr.w), max(wr.x, wr.z));
			float corner = 0.0; 
#if FINE > 0
			if (rims > 2.0 && px < 0.18){ vec4 nook = max(1.0 - ed * 0.55, vec4(0.0)); nook *= nook * step(1.5, dig); corner = max(max(nook.x, nook.y), max(nook.z, nook.w)) * (1.0 - smoothstep(0.08, 0.18, px)); }
#endif
			vis *= 1.0 - 0.55 * corner; c *= 1.0 - 0.20 * corner; // inner corners hold shade and dirt
			if (near > 0.0) c *= 1.0 + ((hf.g - 0.5) * 0.12 - 0.10 * smoothstep(0.66, 0.74, hf.b)) * near; // grain and pits, up close only
			vec3 nm = vec3((s.gb * 2.0 - 1.0) * 0.85, 1.0);
			if (!top){
				float st = texture(noise_tex, vec2(uv.x * 0.9, uv.y * 0.07)).a; float run = S.x > 0.0 ? smoothstep(9.0, 0.0, far.y) : 0.0;
				c *= 1.0 - (0.10 + 0.24 * run) * smoothstep(0.46, 0.74, st);                                   // water stains running down from the top
				drift = smoothstep(2.6, 0.0, high + (m2.g - 0.5) * 3.0) * 0.75; c *= 1.0 - 0.16 * smoothstep(7.0, 1.5, high) * (1.0 - drift); // blown sand and grime at the foot
			} else drift = clamp(corner * 0.55 + sh.y * 1.3 + smoothstep(0.42, 0.66, m2.g) * 0.85, 0.0, 1.0);
			c = mix(c, sand * mix(0.92, 1.06, m2.b), drift); nm.xy *= 1.0 - drift;
			nm.xy += vec2(wr.y - wr.w, wr.z - wr.x) * vec2(0.8, 0.75) + (hf.ra - 0.5) * 0.14 * near * (1.0 - drift); c *= 1.0 + 0.15 * max(wear.x, wear.y);
#ifndef MACHINE
			c *= 1.0 - 0.52 * carve; vis *= 1.0 - 0.45 * carve; nm.y += carve_n * 0.9; c *= 1.0 - 0.40 * band; vis *= 1.0 - 0.3 * band;
#endif
			N = normalize(t * nm.x + b * nm.y + n * nm.z);
		} else if (COLOR.a > 0.6) { c = mix(vec3(0.27, 0.195, 0.140), vec3(0.42, 0.335, 0.262), fract(COLOR.g * 3.7 + rnd)) * mix(0.72, 1.18, m2.r) * mix(0.80, 1.14, s.r); // clay and old metal
			float st = texture(noise_tex, vec2(uv.x * 1.7, uv.y * 0.11)).a; c *= 1.0 - 0.30 * smoothstep(0.46, 0.72, st) * float(!top); c = mix(c, sand * 0.9, (top ? 0.45 : 0.30 * smoothstep(2.2, 0.0, high)) * smoothstep(0.35, 0.7, m2.g)); // runs, and sand lying on it
			
#ifdef MACHINE
		vec2 pf = abs(pq - plate * 0.5) - plate * 0.5; float rim = max(pf.x, pf.y); float seam = smoothstep(-max(0.03, px * 0.8), 0.0, rim) * clamp(0.04 / px, 0.0, 1.0); // riveted plates
		c = mix(vec3(0.098, 0.082, 0.070), vec3(0.205, 0.168, 0.138), clamp(COLOR.g * 2.9 + (one - 0.5) * 0.22 + (m2.r - 0.5) * 0.5, 0.0, 1.0)) * mix(0.86, 1.12, s.r); c *= (1.0 - 0.55 * seam) * (1.0 - 0.45 * band); vec2 fl = abs(fract(vec2(pq.x / (len * 0.31), pq.y / 0.92)) - 0.5); c *= 1.0 - 0.16 * smoothstep(0.485, 0.497, max(fl.x, fl.y)) * step(0.45, one) * clamp(0.03 / px, 0.0, 1.0); // finer lines on some of the plates
		N = normalize(n + t * (one - 0.5) * 0.09 + b * (fract(one * 7.0) - 0.5) * 0.09 + (t * (s.g - 0.5) + b * (s.b - 0.5)) * 0.35); // each plate sits a little askew, so each takes the sun its own way
		c = mix(c, vec3(0.215, 0.135, 0.088), 0.18 * smoothstep(0.54, 0.74, texture(noise_tex, vec2(uv.x * 1.1, uv.y * 0.35) + 0.3).b)); c = mix(c, sand * 0.72, 0.55 * smoothstep(5.0, 0.0, tp.y + (m2.b - 0.5) * 5.0) * step(8.0, abs(tp.z)) + (top ? 0.34 : 0.10) * smoothstep(0.45, 0.62, m2.a)); // scoured dark metal, sand on its feet and in its hollows
#endif
#ifndef MACHINE
			if (S.x > 1.8 || S.x < 0.01){ float row = floor(P.y / 1.7); float len = mix(2.8, 6.5, hash(vec2(row, COLOR.g * 40.0))); float px0 = P.x / len + hash(vec2(row + 7.0, COLOR.g * 20.0)); float one = hash(vec2(floor(px0), row) + COLOR.g * 40.0); vec2 pf = (0.5 - abs(vec2(fract(px0), fract(P.y / 1.7)) - 0.5)) * vec2(len, 1.7); // long plates
				c *= mix(0.90, 1.08, one) * (1.0 - 0.45 * smoothstep(max(0.03, px * 0.8), 0.0, min(pf.x, pf.y)) * clamp(0.04 / px, 0.0, 1.0)); N = normalize(n + t * (one - 0.5) * 0.08 + b * (fract(one * 7.0) - 0.5) * 0.08); }
#endif
			if (S.x > 0.0){ vec4 dig = floor(mod(floor(rims) / vec4(1.0, 3.0, 9.0, 27.0), 3.0)); vec4 ed = vec4(P.y, S.x - P.x, S.y - P.y, P.x); vec4 wr = smoothstep(vec4(max(0.10, px)), vec4(0.0), ed) * step(dig, vec4(0.5)); c *= 1.0 + 0.30 * max(max(wr.x, wr.y), max(wr.z, wr.w)) * clamp(0.10 / px, 0.0, 1.0); vec4 nook = exp(-ed * 1.6) * step(1.5, dig) * clamp(0.5 / px, 0.0, 1.0); float corner = max(max(nook.x, nook.y), max(nook.z, nook.w)); vis *= 1.0 - 0.6 * corner; c *= 1.0 - 0.3 * corner; } }
		else c = mix(vec3(0.30, 0.185, 0.115), vec3(0.62, 0.53, 0.43), fract(COLOR.g * 5.1 + rnd * 3.0)) * mix(0.82, 1.1, m2.g) * mix(0.80, 1.10, texture(noise_tex, vec2(uv.x * 3.1, uv.y * 0.35)).a) * mix(0.86, 1.08, s.r) * (1.0 - 0.30 * cut((fract(dot(tp.xz, vec2(0.62, 0.35))) - 0.5) * 1.4, 0.02, px)) * mix(1.0, 0.80, smoothstep(1.4, 0.0, high) * m2.r);                 // shade cloth
		c *= mix(1.0, 0.10, COLOR.r); vis *= mix(1.0, 0.35, COLOR.r); ALBEDO = c; EMISSION = c * ambient(N, vis);
	}
#ifdef ULTRA
	EMISSION += c * more * clamp(vis / max(sh.x, 0.05), 0.0, 1.0); if (rt) EMISSION = max(EMISSION - c * guessed(N, vis), vec3(0.0));
#endif
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz); ROUGHNESS = 1.0;
	vec2 fin = finish(SCREEN_UV, TIME, VIEWPORT_SIZE.x / VIEWPORT_SIZE.y); EMISSION = grain_soft(EMISSION, fin); ALBEDO = grain_sun(ALBEDO, fin);
#ifdef ULTRA
	if (rt) ALBEDO *= sun_rt; else
#endif
	ALBEDO *= sun_seen(wp + vec3(0.0, 2.6 * smoothstep(600.0, 820.0, length(wp - CAMERA_POSITION_WORLD)) * step(0.8, n.y) * smoothstep(1.5, 2.5, high), 0.0), n); // far away the small things on roofs are no longer drawn, so their shade must go too
 FOG = in_air(air, wp); FOG.rgb = grain_soft(FOG.rgb, fin);
}
