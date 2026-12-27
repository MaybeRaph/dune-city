shader_type spatial;
render_mode diffuse_lambert, specular_disabled, ambient_light_disabled;
#include "arrakis.gdshaderinc"
global uniform float town_time; // stands still while the game is paused
// Everyone walks a straight beat and turns round at each end. The step cycle follows the distance walked, so feet don't slide.
global uniform vec4 crowd; // where the detailed crowd is centred (xyz) and how far it reaches (w)
uniform bool far_crowd = false;
varying vec3 wp; varying vec4 air; varying flat vec4 cu; varying vec3 vc;
void vertex(){
	cu = INSTANCE_CUSTOM; vc = COLOR.rgb; vec3 home = MODEL_MATRIX[3].xyz; float ground = textureLod(near_h, home.xz / NEAR + 0.5, 0.0).r;
	float L = 6.0 + cu.z * 16.0; float speed = cu.y < 0.24 ? 0.0 : 0.95 + cu.y * 0.55; float u = fract((town_time * speed / L + cu.x * 7.0) * 0.5) * 2.0;
	float gone = u < 1.0 ? u : 2.0 - u; float side = u < 1.0 ? 1.0 : -1.0; float edge = min(gone, 1.0 - gone) * L; float turn = 0.5 * smoothstep(0.55, 0.0, edge); // half a turn before the end, half after
	bool leaving = (u < 1.0 && gone < 0.5) || (u >= 1.0 && gone > 0.5); float a = (side > 0.0 ? 0.0 : PI) + (leaving ? -turn : turn) * PI; if (speed == 0.0) a = cu.z * TAU;
	vec3 v = VERTEX; float k = (COLOR.r - 0.5) * 2.0; float step_ph = u * L * PI / 0.74 + cu.x * 40.0; float go = speed == 0.0 ? 0.0 : 1.0 - turn;
	bool is_arm = abs(v.x) > 0.16 && abs(k) > 0.02; float py = is_arm ? 1.42 : 0.88; float th = sin(step_ph) * k * go * (is_arm ? 0.42 : 0.40); float lag = is_arm ? 0.0 : max(0.0, cos(step_ph) * k) * go;
	vec2 q = vec2(v.y - py, v.z); v.y = py + q.x * cos(th) + q.y * sin(th); v.z = q.y * cos(th) - q.x * sin(th); v.y += lag * 0.09 * smoothstep(0.9, 0.0, VERTEX.y);
	if (abs(k) < 0.02) { float hem = smoothstep(1.0, 0.1, VERTEX.y); v.z += hem * sin(step_ph * 2.0 + v.x * 9.0) * 0.035 * go; v.x += hem * sin(step_ph) * 0.045 * go; }
	v.y += abs(cos(step_ph)) * 0.028 * go; v.x += sin(step_ph) * 0.014 * go; v *= 0.93 + 0.13 * fract(cu.x * 13.7);
	if (far_crowd) v *= smoothstep(1330.0, 1050.0, distance(eye.xyz, home)); // too small to see past here
	float c = cos(a); float s = sin(a); v = vec3(v.x * c + v.z * s, v.y, v.z * c - v.x * s); NORMAL = vec3(NORMAL.x * c + NORMAL.z * s, NORMAL.y, NORMAL.z * c - NORMAL.x * s);
	v.z += speed == 0.0 ? 0.0 : (gone - 0.5) * L;
	if (far_crowd && distance(home + vec3(0.0, ground, 0.0), crowd.xyz) < crowd.w) v = vec3(0.0, -50.0, 0.0);
	wp = (MODEL_MATRIX * vec4(v, 1.0)).xyz; wp.y += textureLod(near_h, wp.xz / NEAR + 0.5, 0.0).r; VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	 air = haze(wp, CAMERA_POSITION_WORLD);
}
void fragment(){
	const vec3 cloth[10] = vec3[10](vec3(0.055, 0.045, 0.040), vec3(0.085, 0.066, 0.050), vec3(0.15, 0.105, 0.072), vec3(0.23, 0.165, 0.115), vec3(0.34, 0.265, 0.20), vec3(0.47, 0.39, 0.31), vec3(0.60, 0.52, 0.43), vec3(0.17, 0.155, 0.135), vec3(0.29, 0.275, 0.245), vec3(0.25, 0.130, 0.075));
	int i = int(cu.w * 9.98); vec3 robe = cloth[i]; vec3 wrap = cloth[int(fract(cu.w * 7.3 + cu.x) * 8.98)]; 
	vec3 c = vc.b < 0.2 ? robe : vc.b < 0.5 ? mix(robe, wrap, 0.7) : vc.b < 0.85 ? mix(vec3(0.20, 0.125, 0.085), vec3(0.075, 0.050, 0.036), fract(cu.x * 5.1)) : vec3(0.27, 0.205, 0.145);
	c *= 0.45 + 0.75 * vc.g; float dusty = smoothstep(0.55, 0.0, wp.y - textureLod(near_h, wp.xz / NEAR + 0.5, 0.0).r); c = mix(c, vec3(0.50, 0.415, 0.335), dusty * 0.38); // sand on the hems
	ALBEDO = c; ROUGHNESS = 1.0; vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); EMISSION = c * ambient(n, city_shade(wp, n).x * mix(1.0, 0.6, dusty));
	vec2 fin = finish(SCREEN_UV, TIME, VIEWPORT_SIZE.x / VIEWPORT_SIZE.y); EMISSION = grain_soft(EMISSION, fin); ALBEDO = grain_sun(ALBEDO, fin) * sun_seen(wp + vec3(0.0, 0.3, 0.0), vec3(0.0)); FOG = air; FOG.rgb = grain_soft(FOG.rgb, fin);
}
