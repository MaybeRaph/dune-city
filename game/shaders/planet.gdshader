shader_type spatial;
render_mode cull_front, diffuse_lambert, specular_disabled, ambient_light_disabled;
// The ground of the whole planet, from 100 m up to seeing all of it. One small square of mesh, drawn for every tile that planet.gd asks for.
// It uses the same recipe as ground.gdshader's far land, so a city's own land runs into it without a line.
#include "arrakis.gdshaderinc"
uniform sampler2DArray faces_a : filter_linear_mipmap_anisotropic, repeat_disable; // slope x, slope y, hollows, rock
uniform sampler2DArray faces_b : filter_linear_mipmap, repeat_disable;             // dunes, ice, salt pans
uniform sampler2DArray faces_h : filter_linear, repeat_disable; uniform sampler2DArray tile_h : filter_linear, repeat_enable; uniform sampler2DArray tile_n : filter_linear_mipmap_anisotropic, repeat_enable; // tiles: 0 dunes, 1 rock
uniform sampler2D h_far : filter_linear, repeat_disable; uniform sampler2D n_far : filter_linear_mipmap, repeat_disable; // the land round the city being shown
uniform sampler2D rock_tex : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D sand_tex : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 rock_a = vec3(0.36, 0.280, 0.215); uniform vec3 rock_b = vec3(0.57, 0.470, 0.380); uniform vec3 sand = vec3(0.62, 0.518, 0.428);
uniform mat3 to_world; uniform mat3 to_site; uniform float site_on = 0.0; uniform float site_mesh = 0.0; // site_mesh: the city's own fine ground is drawn, so stay out of its way
uniform vec3 deeps[4]; // places in the deep desert
uniform int towns = 0; uniform vec4 town_at[16]; uniform mat3 town_in[16]; uniform sampler2DArray town_h : filter_linear_mipmap, repeat_disable; // cities seen from too far to draw: a picture of their roofs. town_at: direction, how strongly
uniform vec4 cast = vec4(0.0); uniform vec4 cast_way = vec4(0.0); // the shadow of the ship being watched: x, z, reach, height
const float FAR = 24576.0; const float QUARTER = 0.78539816; const float HALF = QUARTER * PLANET; const float FN = 2048.0; const float FE = 16.0; const float TILE = 4096.0;
const vec3 FACE_N[6] = vec3[6](vec3(1, 0, 0), vec3(-1, 0, 0), vec3(0, 1, 0), vec3(0, -1, 0), vec3(0, 0, 1), vec3(0, 0, -1));
const vec3 FACE_U[6] = vec3[6](vec3(0, 0, -1), vec3(0, 0, 1), vec3(1, 0, 0), vec3(1, 0, 0), vec3(1, 0, 0), vec3(-1, 0, 0));
const vec3 FACE_V[6] = vec3[6](vec3(0, 1, 0), vec3(0, 1, 0), vec3(0, 0, -1), vec3(0, 0, 1), vec3(0, 1, 0), vec3(0, 1, 0));
varying vec3 wp; varying vec3 dir; varying vec2 ab; varying flat int fc; varying float hgt;
vec2 face_uv(vec2 c){ return c / HALF * (FN - 2.0 * FE) / FN * 0.5 + 0.5; }
vec3 aim(int f, vec2 c){ vec2 t = tan(c / PLANET); return normalize(FACE_N[f] + FACE_U[f] * t.x + FACE_V[f] * t.y); }
vec2 on_site(vec3 d, mat3 m){ vec3 q = m * d; if (q.y < 0.5) return vec2(1e6); float l = length(q.xz); return l < 1e-7 ? vec2(0.0) : q.xz * (PLANET * asin(min(l, 1.0)) / l); }
float site_share(vec2 q){ return site_on * (1.0 - smoothstep(9000.0, 11400.0, length(q))); }
float rim(vec2 c){ vec2 a = abs(c); return smoothstep(HALF, HALF - 900.0, max(a.x, a.y)); } // the tiles do not meet across the edge of a face, so there they lie down
float height(int f, vec2 c, vec3 d){
	vec2 u = face_uv(c); float h = textureLod(faces_h, vec3(u, float(f)), 0.0).r; float rock = textureLod(faces_a, vec3(u, float(f)), 0.0).a; float dune = textureLod(faces_b, vec3(u, float(f)), 0.0).r; float r = rim(c);
	h += r * (dune * (textureLod(tile_h, vec3(c / TILE, 0.0), 0.0).r + 2.2 * textureLod(tile_h, vec3(c.yx / (TILE * 4.3), 0.0), 0.0).r) + smoothstep(0.15, 0.7, rock) * textureLod(tile_h, vec3(c / TILE, 1.0), 0.0).r);
	vec2 q = on_site(d, to_site); float k = site_share(q); if (k > 0.0) h = mix(h, textureLod(h_far, q / FAR + 0.5, 0.0).r, k); return h;
}
void vertex(){
	// custom: face, middle of the tile on it, size. The outer ring of points hangs down as a skirt.
	fc = int(INSTANCE_CUSTOM.x + 0.5); float size = INSTANCE_CUSTOM.w; float cell = size / 32.0; vec2 c = INSTANCE_CUSTOM.yz + VERTEX.xz * size; vec3 d = aim(fc, c); float h = height(fc, c, d);
	vec3 up = to_world * d; vec3 at = vec3(up.x, up.y - 1.0, up.z) * PLANET + up * h; float away = distance(CAMERA_POSITION_WORLD, at);
	float k = smoothstep(1.85, 2.45, away / size * 0.5); // slide onto the coarser neighbours before they take over
	if (k > 0.0 && size < 19000.0){ // the largest have nothing coarser to join
		vec2 g = (VERTEX.xz + 0.5) * 16.0; vec2 f = fract(g + 0.001); vec2 o = vec2(f.x > 0.25 ? 1.0 : 0.0, f.y > 0.25 ? 1.0 : 0.0) * cell;
		if (o.x + o.y > 0.0){ vec2 p0 = c - o; vec2 p1 = c + o; if (o.x > 0.0 && o.y > 0.0){ p0 = c + vec2(o.x, -o.y); p1 = c + vec2(-o.x, o.y); } h = mix(h, 0.5 * (height(fc, p0, aim(fc, p0)) + height(fc, p1, aim(fc, p1))), k); }
	}
	if (site_mesh > 0.0){ vec2 q = abs(on_site(d, to_site)); h -= 60.0 * site_mesh * (1.0 - smoothstep(1440.0, 1500.0, max(q.x, q.y))); }
	h += VERTEX.y * size * 0.035; ab = c; dir = d; hgt = h; wp = vec3(up.x, up.y - 1.0, up.z) * PLANET + up * h; VERTEX = wp; NORMAL = up;
}
// Colour and small slopes of the land at c (metres on the ground), with coarse slope n in axes east, up, south.
void soil(vec2 c, vec2 gx, vec2 gy, float y, vec4 nn, float dunes, float dist, float px, float open_, out vec3 col, out float rock, out vec3 push, out float grit){
	vec2 q = nn.xy * 2.0 - 1.0; vec3 n = vec3(q.x, sqrt(max(0.02, 1.0 - dot(q, q))), q.y);
	vec4 m = textureGrad(noise_tex, c / 700.0, gx / 700.0, gy / 700.0); vec4 m2 = textureGrad(noise_tex, c / 83.0, gx / 83.0, gy / 83.0);
	rock = clamp(nn.w * 1.2 + (m2.r - 0.5) * 0.5, 0.0, 1.0); float steep = 1.0 - smoothstep(0.72, 0.93, n.y + (m2.g - 0.5) * 0.25); rock = smoothstep(0.3, 0.6, rock * (0.35 + steep * 0.9) + (nn.z - 0.5) * 0.5);
	vec4 r = vec4(0.5); vec4 r2 = vec4(0.5); vec4 s = vec4(0.5); push = vec3(0.0); const float sc = 90.0;
	if (rock > 0.01){ r = textureGrad(rock_tex, c / sc, gx / sc, gy / sc); r2 = textureGrad(rock_tex, c / (sc * 5.3) + 0.3, gx / (sc * 5.3), gy / (sc * 5.3)); vec2 d = (r.gb * 2.0 - 1.0) * 0.75 * exp(-dist / 1100.0) + (r2.gb * 2.0 - 1.0) * 0.9; push = vec3(d.x, 0.0, d.y); }
	if (rock < 0.99 && dist < 2500.0) s = textureGrad(sand_tex, c / 24.0, gx / 24.0, gy / 24.0); float fine = exp(-dist / 700.0); grit = (s.r - 0.5) * fine;
	float lay = 0.0; if (rock > 0.01 && dist < 3000.0){ float l = y / 34.0 + (m2.r - 0.5) * 0.7 + (m.b - 0.5) * 1.6; float f = fract(l); lay = (fract(sin(floor(l) * 91.7) * 437.5) - 0.5) * 0.55 - 0.40 * smoothstep(0.60, 0.95, f) + 0.12 * smoothstep(0.2, 0.0, f); } lay *= steep * 0.8 + 0.2;
	vec3 rc = mix(rock_a, rock_b, clamp(m.r * 0.6 + (r2.r - 0.45) * 1.6 + 0.1, 0.0, 1.0)) * mix(0.62, 1.30, r.r) * mix(0.66, 1.2, nn.z) * (1.0 + lay * exp(-dist / 1800.0)); rc = mix(rc, rc * vec3(1.03, 0.95, 0.88), smoothstep(0.5, 0.8, m.g));
	vec3 sc2 = sand * mix(0.84, 1.12, m.b) * mix(0.93, 1.07, m2.b) * mix(1.0, mix(0.7, 1.3, s.r), 0.15 + 0.5 * fine);
	float pan = smoothstep(0.45, 0.62, textureGrad(noise_tex, c * vec2(1.0, 2.6) / 1500.0 + 0.4, gx * vec2(1.0, 2.6) / 1500.0, gy * vec2(1.0, 2.6) / 1500.0).a); sc2 *= mix(0.86, 1.06, pan);
	vec3 dune = sand * vec3(0.80, 0.755, 0.70) * mix(0.93, 1.06, m.b) * mix(0.96, 1.04, m2.b) * mix(1.0, mix(0.74, 1.26, s.r), 0.2 + 0.6 * fine); sc2 = mix(sc2, dune, max(open_, dunes));
	vec2 d2 = (s.gb * 2.0 - 1.0) * fine * 0.9; push = push * rock + vec3(d2.x, 0.0, d2.y) * (1.0 - rock); col = mix(sc2, rc, rock);
}
vec2 roofs(int i, vec2 q, float lod){ vec2 u = q / 1792.0 + 0.5; return vec2(textureLod(town_h, vec3(u, float(i)), lod).r, textureLod(town_h, vec3(u, float(i + 8)), lod).r); } // buildings; rocks standing on the plain
float roof(int i, vec2 q, float lod){ vec2 r = roofs(i, q, lod); return max(r.x, r.y); }
void fragment(){
	vec3 d = normalize(dir); vec3 up = to_world * d; vec2 gx = dFdx(ab); vec2 gy = dFdy(ab); float dist = distance(wp, CAMERA_POSITION_WORLD); float px = max(length(gx), length(gy));
	vec2 u = face_uv(ab); float us = (FN - 2.0 * FE) / FN * 0.5 / HALF; vec4 A = textureGrad(faces_a, vec3(u, float(fc)), gx * us, gy * us); vec4 B = textureGrad(faces_b, vec3(u, float(fc)), gx * us, gy * us);
	vec2 q = on_site(d, to_site); float home = site_share(q); vec3 col = vec3(0.0); float rock = 0.0; float hollow = 0.0; vec3 N = vec3(0.0); float grit = 0.0; float pale = 0.0;
	vec3 T = normalize(FACE_U[fc] - d * dot(FACE_U[fc], d)); vec3 S = cross(d, T);
	if (home < 1.0){
		float far_k = rim(ab); float rk = smoothstep(0.15, 0.7, A.a); vec4 a = textureGrad(tile_n, vec3(ab / TILE, 0.0), gx / TILE, gy / TILE); vec4 a2 = textureGrad(tile_n, vec3(ab.yx / (TILE * 4.3), 0.0), gx.yx / (TILE * 4.3), gy.yx / (TILE * 4.3)); vec4 c1 = textureGrad(tile_n, vec3(ab / TILE, 1.0), gx / TILE, gy / TILE); vec4 c2 = textureGrad(tile_n, vec3(ab.yx / (TILE * 5.7) + 0.37, 1.0), gx.yx / (TILE * 5.7), gy.yx / (TILE * 5.7));
		float some = smoothstep(0.30, 0.62, textureLod(noise_tex, ab / 31000.0, 0.0).r) * mix(1.0, 0.45, smoothstep(5.0, 22.0, px)); // from high up the small waves come and go, or their repeat would show
		vec2 sl = (A.xy * 2.0 - 1.0) + far_k * (B.r * ((a.xy * 2.0 - 1.0) * mix(some, 1.0, exp(-px * 0.5)) + (a2.yx * 2.0 - 1.0) * 0.8) + rk * ((c1.xy * 2.0 - 1.0) * 0.75 + (c2.yx * 2.0 - 1.0) * 0.55)); sl *= min(1.0, 0.95 / max(length(sl), 0.001));
		float cav = clamp(A.z + far_k * (rk * ((c1.z - 0.5) * 0.7 + (c2.z - 0.5) * 0.8) + B.r * (a.z - 0.5) * 0.3), 0.0, 1.0); vec4 nn = vec4(sl * 0.5 + 0.5, cav, clamp(A.a * 1.35 + (c1.z - 0.5) * 0.6 * A.a, 0.0, 1.0));
		vec3 push; soil(ab, gx, gy, hgt, nn, B.r, dist, px, 0.0, col, rock, push, grit); float crest = B.r * far_k * (0.6 * (a.w - 0.35) + 0.8 * (a2.w - 0.35)); col *= 1.0 + 0.16 * crest * (1.0 - rock);
		pale = B.b; col = mix(col, sand * vec3(0.99, 0.985, 0.965) * mix(0.88, 1.0, nn.z), 0.60 * B.b * (1.0 - rock)); col = mix(col, vec3(0.80, 0.775, 0.73) * mix(0.85, 1.05, nn.z), smoothstep(0.25, 0.75, B.g + (nn.z - 0.5) * 0.5));
		N = d * sqrt(max(0.05, 1.0 - dot(sl, sl))) + T * (sl.x + push.x * 0.8) + S * (sl.y + push.z * 0.8); hollow = nn.z; N = normalize(N);
	}
	if (home > 0.0){ // the city's own land, as ground.gdshader draws it
		vec2 qx = dFdx(q); vec2 qy = dFdy(q); vec4 nn = textureGrad(n_far, q / FAR + 0.5, qx / FAR, qy / FAR); vec3 c3; float rk; vec3 push; float g2; float open_ = smoothstep(470.0, 700.0, q.y); soil(q, qx, qy, hgt, nn, 0.0, dist, px, open_, c3, rk, push, g2); vec2 sl = nn.xy * 2.0 - 1.0;
		mat3 back = transpose(to_site); vec3 X = normalize(back[0] - d * dot(back[0], d)); vec3 Z = cross(X, d); vec3 n2 = normalize(d * sqrt(max(0.02, 1.0 - dot(sl, sl))) + X * (sl.x + push.x) + Z * (sl.y + push.z)); col = mix(col, c3, home); rock = mix(rock, rk, home); hollow = mix(hollow, nn.z, home); N = normalize(mix(N, n2, home));
	}
	float far_out = 0.0; for (int i = 0; i < 4; i++) far_out = max(far_out, dot(d, deeps[i])); col *= mix(vec3(1.0), vec3(0.62, 0.55, 0.50), rock * smoothstep(0.99396, 0.99875, far_out)); // 11 to 5 km round them the rock is dark
	// Cities too far off to draw: their roofs as a relief, lit by the same sun.
	vec3 glow = vec3(0.0); float seen = 1.0;
	for (int i = 0; i < towns; i++){
		if (dot(d, town_at[i].xyz) < 0.99992) continue;
		vec2 t = on_site(d, town_in[i]); vec2 a = abs(t); if (max(a.x, a.y) > 890.0) continue;
		float w = max(px, 3.5); float lod = log2(w / 3.5); vec2 two = roofs(i, t, lod); float h = max(two.x, two.y); float sx = roof(i, t + vec2(w, 0.0), lod) - roof(i, t - vec2(w, 0.0), lod); float sz = roof(i, t + vec2(0.0, w), lod) - roof(i, t - vec2(0.0, w), lod);
		vec3 sun = town_in[i] * (transpose(to_world) * sun_dir); float cover = 0.0; for (int k = 1; k < 7; k++){ float run = w * 0.9 * float(k); cover = max(cover, roof(i, t + sun.xz * run, lod) - h - sun.y * run); }
		float stone = smoothstep(4.0, 9.0, two.y) * town_at[i].w; float built = max(smoothstep(0.6, 2.4, two.x) * town_at[i].w, stone); mat3 back = transpose(town_in[i]); vec3 wall = normalize(d * 2.0 * w - back[0] * sx - back[2] * sz);
		col = mix(col, mix(vec3(0.50, 0.405, 0.315) * mix(0.85, 1.12, fract(h * 0.37)), rock_a * 1.15, stone), built); N = normalize(mix(N, wall, built * 0.8)); seen *= 1.0 - 0.8 * smoothstep(0.0, 4.0, cover) * town_at[i].w; hollow = mix(hollow, 0.65, built); glow += vec3(1.0, 0.50, 0.18) * built * (1.0 - stone) * haze_k.w * 0.30 * step(0.72, fract(sin(dot(floor(t / 9.0), vec2(12.99, 78.23))) * 437.58));
	}
	vec3 W = normalize(to_world * N); NORMAL = normalize((VIEW_MATRIX * vec4(W, 0.0)).xyz);
	float day = dot(up, sun_dir); float lit = mix(mix(0.10, 0.17, smoothstep(9000.0, 120000.0, rise(CAMERA_POSITION_WORLD))), 1.0, smoothstep(-0.12, 0.22, day)); vec3 flat_ = vec3(dot(W, normalize(vec3(sun_dir.x, 0.0, sun_dir.z))), dot(W, up), 0.0); // the sky is dark on the night side
	float vis = mix(0.55, 1.0, min(hollow * 1.4, 1.0)); float k_up = flat_.y * 0.5 + 0.5; vec3 amb = sky_fill * mix(0.35, 1.0, k_up) * vis * (0.75 + 0.25 * flat_.x) + bounce * (1.15 - 0.75 * k_up) * mix(0.35, 1.0, vis);
	if (cast.z > 0.0){ vec2 o = wp.xz + sun_dir.xz / max(sun_dir.y, 0.08) * (cast.w - wp.y) - cast.xy; if (dot(o, o) < cast.z * cast.z) seen *= 1.0 - 0.86 * smoothstep(3.2, -2.2, ship_outline(o, cast_way)); }
	float space = smoothstep(9000.0, 120000.0, rise(CAMERA_POSITION_WORLD)); col *= mix(vec3(1.0), mix(vec3(1.0, 0.87, 0.72), vec3(1.0, 0.97, 0.93), smoothstep(0.62, 0.8, col.b)) * 0.92, space); // from space the desert is one deep ochre
	vec2 fin = finish(SCREEN_UV, TIME, VIEWPORT_SIZE.x / VIEWPORT_SIZE.y); ROUGHNESS = 1.0; EMISSION = grain_soft(col * amb * lit + glow, fin); ALBEDO = grain_sun(col, fin) * seen * smoothstep(-0.06, 0.10, day);
	FOG = haze(wp, CAMERA_POSITION_WORLD); FOG.rgb = grain_soft(FOG.rgb * lit, fin);
}
