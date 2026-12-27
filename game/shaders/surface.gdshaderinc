#include "arrakis.gdshaderinc"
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
varying vec3 wp; varying vec4 air; varying vec3 wn; varying flat float rnd; varying float big;
#ifdef MACHINE
void vertex(){ VERTEX += CUSTOM0.xyz * folding(MODEL_MATRIX[3].xyz, unit.y); tp = VERTEX;
	float leg = smoothstep(9.0, 15.5, abs(VERTEX.z)) * unit.w; if (leg > 0.0){ float ph = unit.z * 1.15 + floor((VERTEX.x + 16.6) / 7.6) * 2.2 + step(0.0, VERTEX.z) * 3.14; float lift = max(sin(ph), 0.0); VERTEX += vec3(cos(ph) * 1.5, lift * 1.7 * smoothstep(12.0, 0.0, VERTEX.y), 0.0) * leg; } // eight legs, out of step
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); rnd = unit.x; big = 0.5; air = haze(wp, CAMERA_POSITION_WORLD); }
#else
void vertex(){ VERTEX += CUSTOM0.xyz * folding(vec3(INSTANCE_CUSTOM.y, 20.0, INSTANCE_CUSTOM.z), INSTANCE_CUSTOM.w); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); rnd = INSTANCE_CUSTOM.x; big = fract(sin(dot(floor(MODEL_MATRIX[3].xz / 90.0), vec2(12.99, 78.23))) * 437.58); air = haze(wp, CAMERA_POSITION_WORLD); }
#endif
void fragment(){
	vec3 n = normalize(wn); bool top = n.y > 0.8;
	vec3 t = top ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x) + vec3(0.0001, 0.0, 0.0)); vec3 b = cross(n, t);
	vec2 P = vec2(UV.x, 1.0 - UV.y); vec2 S = vec2(UV2.x, 1.0 - UV2.y);
	vec2 uv = vec2(dot(wp, t), top ? -wp.z : wp.y / max(length(n.xz), 0.4)) / 12.0 + vec2(rnd * 7.0, 0.0);
#ifdef MACHINE
	uv = P / 12.0 + vec2(rnd * 7.0 + COLOR.g * 9.0, COLOR.g * 5.0);
#endif
	float px = dot(fwidth(uv), vec2(6.0)); // metres per pixel
	float kind = fract(rnd * 5.3 + COLOR.g * 0.6); vec4 s = texture(wall_tex, vec3(uv, kind < 0.42 ? 0.0 : 1.0));
	vec4 m2 = texture(noise_tex, tp.xz / 53.0 + tp.y / 47.0); vec3 sh = city_shade3(wp, n); float high = sh.z; vec3 N = n; float vis = sh.x; vec3 c; float lamp = 0.0;
	float tone = clamp(COLOR.g * 0.75 + rnd * 0.75 - 0.25 + (big - 0.5) * 0.35 + (m2.a - 0.5) * 0.5, 0.0, 1.0); c = mix(stone_a, stone_b, tone);
	c = mix(c, c * vec3(1.02, 0.945, 0.875), smoothstep(0.55, 0.80, m2.g)); c = mix(c, c * vec3(0.90, 0.965, 1.0), smoothstep(0.54, 0.76, m2.b)); // faint red and cool stains
	if (COLOR.b > 0.01){
		// An opening: follow the line of sight into a box of this depth, and let the sun reach only what it really would.
		float D = COLOR.b * 4.0; vec3 v = normalize(wp - CAMERA_POSITION_WORLD); vec3 l = vec3(dot(v, t), dot(v, b), min(dot(v, n), -0.02)); vec2 lim = (mix(vec2(0.0), S, step(0.0, l.xy)) - P) / (l.xy + vec2(0.00001) * sign(l.xy + 0.00001));
		float far = D / -l.z; float h = min(far, min(lim.x, lim.y)); vec2 q = P + l.xy * h; float z = -l.z * h; bool back = far <= min(lim.x, lim.y);
		N = back ? n : lim.x < lim.y ? -t * sign(l.x) : -b * sign(l.y);
		vec3 sl = vec3(dot(sun_dir, t), dot(sun_dir, b), dot(sun_dir, n)); vec2 ex = q + sl.xy * z / max(sl.z, 0.02); float lit = sl.z > 0.0 && all(greaterThan(ex, vec2(0.0))) && all(lessThan(ex, S)) ? 1.0 : 0.0;
		float deep = clamp(z / D, 0.0, 1.0); vis *= mix(0.55, 0.05, sqrt(deep)); c *= 0.95;
		if (haze_k.w > 0.0){ vec3 id = 
#ifdef MACHINE
 floor(vec3(dot(tp, vec3(1.0)) / 3.1, tp.y / 6.0, tp.z / 5.0))
#else
 floor(vec3(dot(wp, t) / 3.1, wp.y / 6.0, dot(wp, n) / 5.0))
#endif
; float r = fract(sin(dot(id, vec3(12.99, 78.23, 37.72))) * 43758.5); lamp = step(0.80, r) * (0.35 + 1.1 * fract(r * 37.0)) * haze_k.w * (back ? 1.0 : 0.45); }
		if (back) { c *= 0.10; vis *= 0.5; }
		ALBEDO = c * lit; EMISSION = c * ambient(N, vis) * mix(1.0, 0.25, deep) + vec3(1.0, 0.50, 0.17) * lamp;
	} else {
		float drift = 0.0;
		if (COLOR.a > 0.9){
			c *= mix(0.60, 1.30, s.r) * mix(0.84, 1.12, m2.r);
			vec2 far = S - P; vec2 e2 = S.x > 0.0 ? vec2(min(P.x, far.x), top ? min(P.y, far.y) : far.y) : vec2(9.0); float w = (0.07 + 0.16 * m2.b * s.r); float ww = max(w, px); float keep = clamp(w / px, 0.0, 1.0);
			vec2 wear = smoothstep(vec2(ww), vec2(0.0), e2) * keep; vec3 nm = vec3((s.gb * 2.0 - 1.0) * 0.85, 1.0);
			if (!top){
				float st = texture(noise_tex, vec2(uv.x * 0.9, uv.y * 0.07)).a; float run = S.x > 0.0 ? smoothstep(9.0, 0.0, far.y) : 0.0;
				c *= 1.0 - (0.10 + 0.24 * run) * smoothstep(0.46, 0.74, st);                                   // water stains running down from the top
				drift = smoothstep(2.6, 0.0, high + (m2.g - 0.5) * 3.0) * 0.75; c *= 1.0 - 0.16 * smoothstep(7.0, 1.5, high) * (1.0 - drift); // blown sand and grime at the foot
			} else drift = clamp(sh.y * 1.3 + smoothstep(0.42, 0.66, m2.g) * 0.85, 0.0, 1.0);
			c = mix(c, sand * mix(0.92, 1.06, m2.b), drift); nm.xy *= 1.0 - drift;
			nm.xy += vec2(wear.x * (P.x < far.x ? -1.0 : 1.0), wear.y * (P.y < far.y && top ? -1.0 : 1.0)) * 0.8; c *= 1.0 + 0.13 * max(wear.x, wear.y);
			N = normalize(t * nm.x + b * nm.y + n * nm.z);
		} else if (COLOR.a > 0.6) { c = mix(vec3(0.27, 0.195, 0.140), vec3(0.42, 0.335, 0.262), fract(COLOR.g * 3.7 + rnd)) * mix(0.72, 1.18, m2.r) * mix(0.80, 1.14, s.r); // clay and old metal
			float st = texture(noise_tex, vec2(uv.x * 1.7, uv.y * 0.11)).a; c *= 1.0 - 0.30 * smoothstep(0.46, 0.72, st) * float(!top); c = mix(c, sand * 0.9, (top ? 0.45 : 0.30 * smoothstep(2.2, 0.0, high)) * smoothstep(0.35, 0.7, m2.g)); // runs, and sand lying on it
			
#ifdef MACHINE
		vec2 pl = P / vec2(3.1, 1.9); pl.x += 0.5 * mod(floor(pl.y), 2.0); vec2 pf = abs(fract(pl) - 0.5); float pw = max(px * 0.5, 0.018); float seam = smoothstep(0.5 - pw * 1.6, 0.5 - pw * 0.4, max(pf.x, pf.y)) * clamp(0.05 / px, 0.0, 1.0); float one = fract(sin(dot(floor(pl) + COLOR.g * 40.0, vec2(12.99, 78.23))) * 437.58); // riveted plates
		c = mix(vec3(0.098, 0.082, 0.070), vec3(0.205, 0.168, 0.138), clamp(COLOR.g * 2.6 + (one - 0.5) * 0.35 + (m2.r - 0.5) * 0.5, 0.0, 1.0)) * mix(0.86, 1.12, s.r); c *= 1.0 - 0.45 * seam; c = mix(c, vec3(0.235, 0.135, 0.080), 0.30 * smoothstep(0.54, 0.74, texture(noise_tex, vec2(uv.x * 1.1, uv.y * 0.35) + 0.3).b)); c = mix(c, sand * 0.72, 0.55 * smoothstep(5.0, 0.0, tp.y + (m2.b - 0.5) * 5.0) * step(8.0, abs(tp.z)) + (top ? 0.34 : 0.10) * smoothstep(0.45, 0.62, m2.a)); // scoured dark metal, sand on its feet and in its hollows
#endif
			if (S.x > 0.0) { vec2 e2 = min(P, S - P); c *= 1.0 + 0.22 * smoothstep(max(0.10, px), 0.0, min(e2.x, e2.y)) * clamp(0.10 / px, 0.0, 1.0); } }
		else c = mix(vec3(0.30, 0.185, 0.115), vec3(0.62, 0.53, 0.43), fract(COLOR.g * 5.1 + rnd * 3.0)) * mix(0.82, 1.1, m2.g);                 // shade cloth
		c *= mix(1.0, 0.10, COLOR.r); vis *= mix(1.0, 0.35, COLOR.r); ALBEDO = c; EMISSION = c * ambient(N, vis);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz); ROUGHNESS = 1.0;
	vec2 fin = finish(SCREEN_UV, TIME, VIEWPORT_SIZE.x / VIEWPORT_SIZE.y); EMISSION = grain_soft(EMISSION, fin); ALBEDO = grain_sun(ALBEDO, fin) * sun_seen(wp + vec3(0.0, 2.6 * smoothstep(600.0, 820.0, length(wp - CAMERA_POSITION_WORLD)) * step(0.8, n.y) * smoothstep(1.5, 2.5, high), 0.0), n); // far away the small things on roofs are no longer drawn, so their shade must go too
 FOG = air; FOG.rgb = grain_soft(FOG.rgb, fin);
}
