shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "arrakis.gdshaderinc"
global uniform float town_time; // stands still while the game is paused
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; uniform float amount = 1.5; uniform vec3 tint = vec3(0.8, 0.68, 0.54);
varying flat vec4 cu;
void vertex(){
	cu = INSTANCE_CUSTOM; vec2 sz = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)); vec3 o = MODEL_MATRIX[3].xyz;
	vec3 r = INV_VIEW_MATRIX[0].xyz; vec3 w = o + r * VERTEX.x * sz.x + vec3(0.0, 1.0, 0.0) * (VERTEX.y + 0.5) * sz.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment(){
	vec2 p = UV * 2.0 - 1.0; float e = smoothstep(1.0, 0.1, length(p * vec2(1.0, 1.05))); if (e < 0.004) discard;
	float n = texture(noise_tex, UV * vec2(0.16, 0.10) + vec2(-town_time * 0.02, -town_time * 0.012) + cu.xy).r * 0.6 + texture(noise_tex, UV * vec2(0.5, 0.3) + vec2(-town_time * 0.03, -town_time * 0.02) + cu.yz).g * 0.4;
	float a = e * smoothstep(0.30, 0.72, n) * amount * cu.w; if (a < 0.004) discard;
	ALPHA = a; ALBEDO = grain_soft(tint, finish(SCREEN_UV, TIME, VIEWPORT_SIZE.x / VIEWPORT_SIZE.y));
}
