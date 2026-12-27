// Shared light model: one hard sun (Godot's light), plus fill, sand bounce, city shading and haze from here.
global uniform vec3 sky_fill; global uniform vec3 bounce; global uniform vec3 haze_col; global uniform vec3 haze_far;
global uniform vec4 haze_k; // x density, y height falloff metres, z unused, w lamps lit 0..1
global uniform vec3 sun_dir;
global uniform sampler2D near_h : filter_linear, repeat_disable;
global uniform sampler2D occ_a : filter_linear, repeat_disable;   // building heights, lightly blurred
global uniform sampler2D occ_b : filter_linear, repeat_disable;   // ~12 m blur
global uniform sampler2D occ_c : filter_linear, repeat_disable;   // ~35 m blur
global uniform vec4 eye; // camera position, w: scale on every detail distance
// 0 = full detail, 1 = folded down to what the next, simpler version shows. Matches the distance Godot switches at.
float folding(vec3 centre, float end){ return end > 0.0 ? smoothstep(0.70, 0.97, distance(eye.xyz, centre) / (end * eye.w)) : 0.0; }
const float NEAR = 3072.0; const float CITY = 1792.0;
// Stored sunlight (scripts/sunmap.gd): how high the shade reaches at each spot. sun_store: 0 = live shadows only, 1 = the stored map.
global uniform sampler2D sun_city : filter_linear, repeat_disable; global uniform sampler2D sun_land : filter_linear, repeat_disable; global uniform float sun_store;
float shade_at(sampler2D m, vec2 w, float size, float n, float y, float soft){
	vec2 t = (w / size + 0.5) * n - 0.5; vec2 f = fract(t); vec4 h = textureGather(m, (floor(t) + 1.0) / n, 0); // four neighbours: (0,1) (1,1) (1,0) (0,0)
	vec4 l = clamp((vec4(y) - h) / soft + 0.5, 0.0, 1.0); return mix(mix(l.w, l.z, f.x), mix(l.x, l.y, f.x), f.y);
}
float sun_seen(vec3 p, vec3 n){
	vec2 w = p.xz + n.xz * 0.8; float r = max(abs(w.x), abs(w.y)); float s = 1.0;
	if (r > NEAR * 0.5 - 2.0) return 1.0;
	bool city = r < CITY * 0.5 - 2.0; // in the city: the full map from afar; close up only the shade of the mountains, since live shadows do the rest
	if (city && sun_store > 0.0) s = mix(1.0, shade_at(sun_city, w, CITY, 4096.0, p.y + 0.25, 0.5), sun_store);
	if (!city || sun_store < 1.0) s *= mix(1.0, shade_at(sun_land, w, NEAR, 2048.0, p.y + 1.5, 3.0), smoothstep(NEAR * 0.5 - 2.0, NEAR * 0.5 - 120.0, r));
	return s;
}
// How much sky a point sees, and how much sand gathers there. Works for any building with no bake.
vec3 city_shade3(vec3 p, vec3 n){ // z: height above the sand
	vec2 uv = p.xz / CITY + 0.5;
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) return vec3(1.0, 0.0, 99.0);
	float g = textureLod(near_h, p.xz / NEAR + 0.5, 0.0).r;
	vec2 o = n.xz / CITY; float y = p.y - g;
	float a = textureLod(occ_a, uv + o * 1.5, 0.0).r - y;
	float b = textureLod(occ_b, uv + o * 7.0, 0.0).r - y;
	float c = textureLod(occ_c, uv + o * 18.0, 0.0).r - y;
	float v = (1.0 - 0.45 * smoothstep(0.0, 3.5, a)) * (1.0 - 0.55 * smoothstep(0.0, 11.0, b)) * (1.0 - 0.4 * smoothstep(0.0, 22.0, c));
	return vec3(v, smoothstep(0.1, 1.6, a) * smoothstep(0.6, 0.95, n.y), y);
}
vec2 city_shade(vec3 p, vec3 n){ return city_shade3(p, n).xy; }
vec3 ambient(vec3 n, float vis){
	float up = n.y * 0.5 + 0.5;
	float facing = 0.75 + 0.25 * dot(n, normalize(vec3(sun_dir.x, 0.0, sun_dir.z)));
	return sky_fill * mix(0.35, 1.0, up) * vis * facing + bounce * (1.15 - 0.75 * up) * mix(0.35, 1.0, vis);
}
vec4 haze(vec3 p, vec3 cam){
	vec3 d = p - cam; float L = length(d); float k = haze_k.x;
	float hf = haze_k.y; float dy = d.y / hf; float e = abs(dy) < 0.001 ? 1.0 : (1.0 - exp(-dy)) / dy;
	float t = k * L * exp(-max(cam.y, 0.0) / hf) * e * 1.0 + k * 0.35 * L;
	float f = 1.0 - exp(-t);
	float s = pow(max(dot(d / L, sun_dir), 0.0), 6.0);
	return vec4(mix(haze_col, haze_far, smoothstep(0.35, 0.95, f)) * (1.0 + 0.35 * s), f);
}

// Film finish, inside the surface shaders so it needs no full-screen pass: darker corners, a trace of flicker, and grain. In both films grain sits in the
// shadows and mid tones and is nearly gone in bright sunlit stone and sky, so it goes on the soft light and the haze, and barely on direct sun.
global uniform sampler2D grain_tex : filter_linear, repeat_enable; const float GRAIN = 0.30; global uniform vec4 film; // x grain amount, y vignette amount, z flicker (about 1)
vec2 finish(vec2 suv, float t, float aspect){ // x: brightness of the lens and frame, y: grain, about -1..1
	float f = floor(t * 24.0); vec2 j = fract(vec2(f * 0.7549, f * 0.5698)); vec2 p = suv * vec2(aspect, 1.0) * 2160.0;
	vec2 k = textureLod(grain_tex, p / 620.0 + j, 0.0).rg; vec2 c = suv - 0.5;
	return vec2(film.z * (1.0 - 0.42 * film.y * smoothstep(0.12, 0.62, dot(c, c) * 1.25)), (k.r + k.g - 1.0) * film.x);
}
vec3 grain_soft(vec3 c, vec2 fin){ return c * fin.x * (1.0 + fin.y * GRAIN / (1.0 + 7.0 * c.g)); }
vec3 grain_sun(vec3 c, vec2 fin){ return c * fin.x * (1.0 + fin.y * GRAIN * 0.12); }
