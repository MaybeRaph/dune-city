shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "arrakis.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; uniform float amount = 0.3; uniform vec3 tint = vec3(0.8, 0.68, 0.54);
varying flat vec4 cu; varying float seen;
void vertex(){
	cu = INSTANCE_CUSTOM; vec2 sz = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)); vec3 o = MODEL_MATRIX[3].xyz;
	vec3 r = INV_VIEW_MATRIX[0].xyz; vec3 w = o + r * VERTEX.x * sz.x + vec3(0.0, 1.0, 0.0) * (VERTEX.y + 0.5) * sz.y;
	seen = storm.y > 0.0 ? 1.0 - storm_air(w).a : 1.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment(){
	vec2 p = UV * 2.0 - 1.0; float n = texture(noise_tex, UV * vec2(0.45, 0.3) + vec2(-gust.y * 0.0006, TIME * 0.002) + cu.xy).r * 0.6 + texture(noise_tex, UV * vec2(1.3, 0.8) + vec2(-gust.y * 0.0015, 0.0) + cu.yz).g * 0.4;
	float e = smoothstep(1.0, 0.1, length(p * vec2(1.0, 1.05))); ALPHA = e * smoothstep(0.42, 0.78, n) * amount * (0.5 + cu.w) * seen; ALBEDO = grain_soft(tint, finish(SCREEN_UV, TIME, VIEWPORT_SIZE.x / VIEWPORT_SIZE.y));
}
