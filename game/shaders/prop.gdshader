shader_type spatial;
render_mode diffuse_lambert, specular_disabled, ambient_light_disabled, cull_disabled;
#include "arrakis.gdshaderinc"
// Palms. Vertex color: g shade, b 0 = bark, .75 = green leaf, 1 = dry leaf
uniform float fade_in = 0.0; uniform float fade_out = 9999.0; varying flat float seen;
varying vec3 wp; varying vec4 air; varying vec3 vc; varying float rnd; varying vec3 lp;
void vertex(){
	vc = COLOR.rgb; lp = VERTEX; vec3 o = MODEL_MATRIX[3].xyz; rnd = fract(o.x * 0.137 + o.z * 0.071); float k = smoothstep(0.2, 1.0, VERTEX.y / 17.0);
	VERTEX.x += k * k * (sin(TIME * 0.7 + o.x * 0.05) * 0.16 + (COLOR.b > 0.1 ? sin(TIME * 2.3 + VERTEX.z * 0.8 + o.z) * 0.07 : 0.0)); if (gust.z > 0.0){ float g = k * k * gust.z * (1.5 + 0.55 * sin(TIME * 2.7 + o.z * 0.031) + 0.35 * sin(TIME * 4.9 + o.x * 0.17) + (COLOR.b > 0.1 ? 0.30 * sin(TIME * 9.0 + VERTEX.z * 1.7 + o.x) : 0.0)); VERTEX.xz += (transpose(mat3(MODEL_MATRIX)) * vec3(WIND.x, 0.0, WIND.y)).xz * g; } wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float far = distance(eye.xyz, o) / eye.w; seen = far < fade_out - 60.0 ? (fade_in > 0.0 ? smoothstep(fade_in, fade_in + 60.0, far) : 1.0) : -smoothstep(fade_out, fade_out - 60.0, far) - 0.001;
	 air = haze(wp, CAMERA_POSITION_WORLD);
}
void fragment(){
	if (abs(seen) < 0.999) { float h = fract(sin(dot(floor(FRAGCOORD.xy / 1.5), vec2(12.99, 78.23))) * 437.58); if (seen < 0.0 ? h > -seen : 1.0 - h > seen) discard; } // the two versions share the pixels between them
	vec3 c = vc.b < 0.3 ? vec3(0.27, 0.205, 0.150) : vc.b < 0.9 ? mix(vec3(0.155, 0.155, 0.085), vec3(0.235, 0.215, 0.125), rnd) : vec3(0.36, 0.27, 0.175);
	float bark = 1.0; vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (vc.b < 0.3){ // the trunk: rows of cut leaf stumps, drawn, not modelled
		float t = lp.y / 17.0; float row = lp.y / 0.30; float a = atan(lp.z + 0.4 * t * t, lp.x - 0.9 * t * t) / 6.2832 * 9.0 + 0.5 * mod(floor(row), 2.0); vec2 q = vec2(abs(fract(a) - 0.5) * 2.0, fract(row)); float edge = q.y - 0.55 * q.x; float id = fract(sin(dot(floor(vec2(a, row)), vec2(12.99, 78.23))) * 437.58);
		float fine = smoothstep(0.30, 0.12, fwidth(row)); bark = mix(0.80, mix(0.32, 1.25, smoothstep(-0.05, 0.75, edge)) * mix(0.72, 1.18, id), fine); n = normalize(n + vec3(0.0, 0.55 * (q.y - 0.4) * fine, 0.0)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	}
	c *= (0.35 + 0.95 * mix(vc.g, 0.62, step(vc.b, 0.3))) * bark; ALBEDO = c; ROUGHNESS = 1.0; EMISSION = c * ambient(n, 0.5 + 0.4 * vc.g);
	float lit = sun_seen(wp + vec3(0.0, 0.5, 0.0), vec3(0.0)); ALBEDO *= lit; if (vc.b > 0.3) BACKLIGHT = c * 0.9 * lit;
#ifdef ULTRA
	{ vec3 more = vec3(0.0); float o1 = 1.0; float o2 = 1.0; if (haze_k.w > 0.0){ traced(vec2(-9.0), wp, vec3(0.0, 0.3, 0.0), more, o1, o2); EMISSION += c * more; } }
#endif
	vec2 fin = finish(SCREEN_UV, TIME, VIEWPORT_SIZE.x / VIEWPORT_SIZE.y); EMISSION = grain_soft(EMISSION, fin); ALBEDO = grain_sun(ALBEDO, fin); FOG = in_air(air, wp); FOG.rgb = grain_soft(FOG.rgb, fin);
}
