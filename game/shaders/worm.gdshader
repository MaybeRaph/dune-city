shader_type spatial;
render_mode diffuse_lambert, specular_disabled, ambient_light_disabled, cull_disabled;
#include "arrakis.gdshaderinc"
global uniform float town_time; // stands still while the game is paused
// The worm. Vertex color: r zone (0 hide, .5 throat, 1 teeth), g shade, b depth down the throat. `gape` opens its mouth, `sway` bends the whole body.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; uniform sampler2DArray wall_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 lying = vec4(0.0); /* one that is ridden lies along the sand: how far its tail trails to the side and down, where the riders stand, 1 */ uniform float gape = 0.0; uniform vec2 sway = vec2(0.0); uniform vec3 sand = vec3(0.62, 0.518, 0.428);
varying vec3 wp; varying vec3 tp; varying vec4 air; varying vec3 vc;
void vertex(){
	vc = COLOR.rgb; tp = VERTEX; float up = clamp(VERTEX.y / 120.0, 0.0, 1.1); float lip = smoothstep(88.0, 122.0, VERTEX.y); if (vc.r > 0.2) lip = 1.0 - vc.b * 0.35;
	VERTEX.xz *= 1.0 + lip * mix(-0.42, 0.13, gape) + 0.012 * sin(town_time * 1.7 + VERTEX.y * 0.16); VERTEX.xz += sway * up * up * 26.0;
	if (lying.w > 0.5) { float q = clamp((lying.z - VERTEX.y) / lying.z, 0.0, 1.0); VERTEX.x += lying.x * q * q + 2.6 * q * sin(VERTEX.y * 0.07 + town_time * 1.6); float nose = clamp((VERTEX.y - lying.z) / 39.0, 0.0, 1.0); VERTEX.z += lying.y * q * q - 12.0 * nose * nose; }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; air = haze(wp, CAMERA_POSITION_WORLD);
}
void fragment(){
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); float a = atan(tp.z, tp.x) / 6.2832; vec4 m = texture(noise_tex, vec2(a * 3.0, tp.y / 60.0)); vec4 m2 = texture(noise_tex, vec2(a * 9.0, tp.y / 11.0)); vec4 s = texture(wall_tex, vec3(vec2(a * 6.0, tp.y / 21.0), 0.0)); vec4 s2 = texture(wall_tex, vec3(vec2(a * 17.0 + 0.3, tp.y / 7.0), 0.0)); float crag = s.a * mix(0.55, 1.0, s2.a); // the same beds and joints as the cliffs, bent round a body: old, cracked hide
	vec3 c; float vis = mix(0.35, 1.0, vc.g);
	if (vc.r < 0.2){ // old hide: pale where the plates stand proud, sand caught in the folds
		c = mix(vec3(0.105, 0.080, 0.062), vec3(0.315, 0.250, 0.195), clamp(vc.g * 0.75 + (m.r - 0.5) * 0.45 + (m2.g - 0.5) * 0.5, 0.0, 1.0)) * mix(0.55, 1.35, s.r) * mix(0.72, 1.22, s2.r) * mix(0.45, 1.0, crag); vis *= mix(0.35, 1.0, crag); c = mix(c, sand * 0.85, smoothstep(0.55, 1.0, n.y + (m2.b - 0.5) * 0.8) * 0.55 + 0.25 * smoothstep(0.55, 0.75, m.b));
	} else if (vc.r < 0.8){ c = mix(vec3(0.150, 0.085, 0.062), vec3(0.030, 0.012, 0.010), smoothstep(0.0, 0.55, vc.b)) * mix(0.7, 1.3, m2.r); vis *= 1.0 - 0.9 * smoothstep(0.0, 0.7, vc.b); }
	else { c = mix(vec3(0.24, 0.17, 0.115), vec3(0.66, 0.565, 0.445), vc.g) * mix(0.8, 1.1, m2.r) * (1.0 - 0.75 * smoothstep(0.1, 0.8, vc.b)); vis *= 1.0 - 0.7 * vc.b; }
	vec3 T = normalize(vec3(-n.z, 0.0, n.x) + vec3(0.0001, 0.0, 0.0)); vec3 B = cross(n, T); vec2 rel = (s.gb - 0.5) * 3.4 + (s2.gb - 0.5) * 2.4; vec3 N = normalize(n + (T * rel.x + B * rel.y + (m2.rgb - 0.5) * 0.35) * step(vc.r, 0.2)); NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz); ROUGHNESS = 1.0;
	ALBEDO = c * (vc.r > 0.2 ? 1.0 - 0.8 * smoothstep(0.15, 0.6, vc.b) : 1.0); EMISSION = c * ambient(N, vis);
#ifdef ULTRA
	{ vec3 more = vec3(0.0); float o1 = 1.0; float o2 = 1.0; if (haze_k.w > 0.0){ traced(vec2(-9.0), wp, vec3(0.0, 0.3, 0.0), more, o1, o2); EMISSION += c * more; } }
#endif
	vec2 fin = finish(SCREEN_UV, TIME, VIEWPORT_SIZE.x / VIEWPORT_SIZE.y); EMISSION = grain_soft(EMISSION, fin); ALBEDO = grain_sun(ALBEDO, fin); FOG = in_air(air, wp); FOG.rgb = grain_soft(FOG.rgb, fin);
}
