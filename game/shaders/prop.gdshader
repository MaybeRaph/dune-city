shader_type spatial;
render_mode diffuse_lambert, specular_disabled, ambient_light_disabled, cull_disabled;
#include "arrakis.gdshaderinc"
// Palms. Vertex color: g shade, b 0 = bark, .75 = green leaf, 1 = dry leaf
uniform float fade_in = 0.0; uniform float fade_out = 9999.0; varying flat float seen;
varying vec3 wp; varying vec4 air; varying vec3 vc; varying float rnd;
void vertex(){
	vc = COLOR.rgb; vec3 o = MODEL_MATRIX[3].xyz; rnd = fract(o.x * 0.137 + o.z * 0.071); float k = smoothstep(0.2, 1.0, VERTEX.y / 17.0);
	VERTEX.x += k * k * (sin(TIME * 0.7 + o.x * 0.05) * 0.16 + (COLOR.b > 0.1 ? sin(TIME * 2.3 + VERTEX.z * 0.8 + o.z) * 0.07 : 0.0)); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float far = distance(eye.xyz, o) / eye.w; seen = far < fade_out - 60.0 ? (fade_in > 0.0 ? smoothstep(fade_in, fade_in + 60.0, far) : 1.0) : -smoothstep(fade_out, fade_out - 60.0, far) - 0.001;
	 air = haze(wp, CAMERA_POSITION_WORLD);
}
void fragment(){
	if (abs(seen) < 0.999) { float h = fract(sin(dot(floor(FRAGCOORD.xy / 1.5), vec2(12.99, 78.23))) * 437.58); if (seen < 0.0 ? h > -seen : 1.0 - h > seen) discard; } // the two versions share the pixels between them
	vec3 c = vc.b < 0.3 ? vec3(0.27, 0.205, 0.150) : vc.b < 0.9 ? mix(vec3(0.155, 0.155, 0.085), vec3(0.235, 0.215, 0.125), rnd) : vec3(0.36, 0.27, 0.175);
	c *= 0.35 + 0.95 * vc.g; vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); ALBEDO = c; ROUGHNESS = 1.0; EMISSION = c * ambient(n, 0.5 + 0.4 * vc.g);
	float lit = sun_seen(wp + vec3(0.0, 0.5, 0.0), vec3(0.0)); ALBEDO *= lit; if (vc.b > 0.3) BACKLIGHT = c * 0.9 * lit;
	vec2 fin = finish(SCREEN_UV, TIME, VIEWPORT_SIZE.x / VIEWPORT_SIZE.y); EMISSION = grain_soft(EMISSION, fin); ALBEDO = grain_sun(ALBEDO, fin); FOG = air; FOG.rgb = grain_soft(FOG.rgb, fin);
}
