shader_type canvas_item;
// One block of dark stone behind every panel: sides that slope, a worn edge that catches light from above, one engraved line,
// and, where something needs attention, light leaking in along one edge.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 size = vec2(100.0);
uniform float k = 1.0;
uniform float foot = 0.0;      // how much narrower the top is than the base, each side; below zero it hangs like a lintel
uniform float solid = 0.95;
uniform float groove = 6.0;    // how far in the engraved line runs, 0 for none
uniform vec4 seam = vec4(0.0); // the light
uniform int side = 0;          // where it leaks in: 1 left, 2 right, 3 top, 4 bottom
varying vec2 p;
void vertex() { p = VERTEX; }
void fragment() {
	float s = foot > 0.0 ? foot * (1.0 - p.y / size.y) : -foot * p.y / size.y;
	vec4 e = vec4(p.x - s, size.x - s - p.x, p.y, size.y - p.y) / k; // left, right, top, bottom
	vec2 o = -min(min(e.xz, e.yw), vec2(0.0)); float in_x = min(e.x, e.y); float in_y = min(e.z, e.w); float d = min(in_x, in_y);
	if (d < 0.0) { float q = length(o); COLOR = vec4(0.02, 0.012, 0.008, 0.42 * exp(-q / 7.0) * smoothstep(22.0, 12.0, q)); }
	else {
		vec2 w = p / k; float a = texture(noise_tex, w / vec2(620.0, 150.0)).r; float b = texture(noise_tex, w / vec2(190.0, 60.0) + 0.37).g; float g = fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
		float r = texture(noise_tex, (w + vec2(-1.2, -1.6)) / vec2(190.0, 60.0) + 0.37).g - b; // which way the rough face leans, for a little relief
		vec3 c = vec3(0.108, 0.085, 0.066) * (0.50 + 0.46 * a + 0.34 * b - 1.15 * r + 0.07 * (g - 0.5)) * mix(1.22, 0.82, clamp(p.y / size.y, 0.0, 1.0));
		bool up = e.z <= min(d + 0.01, e.w); bool left = e.x <= d + 0.01; bool low = e.w <= d + 0.01;
		float face = up ? 1.0 : left ? 0.55 : low ? -0.55 : -0.25; // which way the worn edge faces the light
		c += vec3(0.30, 0.235, 0.165) * max(face, 0.0) * smoothstep(2.2, 0.4, d) * (0.6 + 0.7 * b); c *= 1.0 + 0.7 * min(face, 0.0) * smoothstep(3.0, 0.0, d);
		if (groove > 0.0) { float l = d - groove; c *= 1.0 - 0.62 * smoothstep(1.0, 0.35, abs(l)); c += vec3(0.105, 0.083, 0.060) * smoothstep(0.9, 0.2, abs(l - 1.25)) * (face > 0.0 ? 0.55 : 1.0); }
		if (side > 0) { float q = side == 1 ? e.x : side == 2 ? e.y : side == 3 ? e.z : e.w; c += seam.rgb * seam.a * (1.0 * smoothstep(3.4, 2.4, q) + 0.30 * exp(-q / 16.0) + 0.10 * exp(-q / 70.0)); }
		COLOR = vec4(c, solid * smoothstep(0.0, 1.0 / k, d));
	}
}
