shader_type canvas_item;
uniform sampler2D grain_tex : filter_linear, repeat_enable; uniform float strength = 0.03; uniform float vignette = 0.16; uniform vec2 res = vec2(3840.0, 2160.0);
void fragment(){
	vec2 j = fract(vec2(floor(TIME * 24.0) * 0.379, floor(TIME * 24.0) * 0.713)); float g = texture(grain_tex, UV * res / 300.0 + j).r - 0.5;
	float v = vignette * smoothstep(0.45, 1.0, length((UV - 0.5) * vec2(1.25, 1.0))); float a = abs(g) * strength * 2.0;
	COLOR = vec4(vec3(step(0.0, g)) * a / max(a + v, 0.0001), a + v);
}
