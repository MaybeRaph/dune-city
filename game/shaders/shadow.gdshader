shader_type spatial;
render_mode unshaded;
// Terrain seen only by the sun: a coarse copy that sits slightly low, so it never shadows the fine surface it stands for.
uniform sampler2D h_near : filter_linear, repeat_disable;
void vertex(){ vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wp.y += textureLod(h_near, wp.xz / 3072.0 + 0.5, 0.0).r - 1.2; VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; }
void fragment(){ ALBEDO = vec3(0.0); }
