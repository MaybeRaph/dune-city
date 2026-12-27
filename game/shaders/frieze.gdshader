shader_type canvas_item;
// The carved history of the city. Light has reached as far as the city has come; the rest waits in shade.
uniform float lit = 0.5;
void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb; float l = dot(c, vec3(0.33)); float x = UV.x + (UV.y - 0.5) * 0.02;
	vec3 shade = vec3(l) * vec3(0.30, 0.27, 0.26); vec3 sun = c * vec3(1.30, 1.15, 1.00);
	vec3 o = mix(shade, sun, smoothstep(lit + 0.004, lit - 0.012, x)); o += c * vec3(1.0, 0.55, 0.22) * exp(-abs(x - lit) * 70.0) * step(lit, 0.995);
	float y = UV.y * 0.18; // the panel is cut back into the slab: its top and left edges throw a shadow
	o *= 0.25 + 0.75 * smoothstep(0.0, 0.012, y) * smoothstep(0.0, 0.007, UV.x); o += vec3(0.25, 0.19, 0.13) * (step(0.9985, UV.x) + step(0.1785, y)); COLOR = vec4(o, 1.0);
}
