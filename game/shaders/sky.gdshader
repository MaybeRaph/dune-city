shader_type sky;
#include "arrakis.gdshaderinc"
uniform vec3 top = vec3(0.6); uniform vec3 horizon = vec3(0.85); uniform vec3 sun_col = vec3(1.0); uniform float disc = 0.0; uniform vec3 sdir = vec3(0.0, 1.0, 0.0);
void sky(){
	vec3 o = POSITION + vec3(0.0, PLANET, 0.0); float far = length(o); float alt = far - PLANET; float up = dot(EYEDIR, o / far); float dip = alt > 1.0 ? sqrt(max(0.0, 1.0 - PLANET * PLANET / (far * far))) : 0.0;
	float y = max(mix(EYEDIR.y, up + dip, bend), 0.0); vec3 c = mix(horizon, top, 1.0 - exp(-y * 3.2));
	float d = max(dot(EYEDIR, sdir), 0.0); c += sun_col * (pow(d, 8.0) * 0.10 + pow(d, 90.0) * 0.18) + sun_col * smoothstep(0.99985, 0.99992, d) * disc;
	if (storm.y > 0.0 && !AT_CUBEMAP_PASS){ vec4 g = storm_air(POSITION + EYEDIR * 60000.0); c = c * (1.0 - g.a) + g.rgb; }
#ifdef ULTRA
	if (!AT_CUBEMAP_PASS && alt < 2600.0){ vec4 g = in_air(vec4(0.0), POSITION + EYEDIR * 60000.0); c = c * (1.0 - g.a) + g.rgb * g.a; }
#endif
	if (bend >= 1.0 && alt > 2600.0){ // leaving the air: it thins to a glowing rim, and behind it is the dark
		float low = up > 0.0 ? alt : length(cross(o, EYEDIR)) - PLANET; float high = smoothstep(6000.0, 120000.0, alt); float air = exp(-max(low - mix(2600.0, 900.0, high), 0.0) / mix(3400.0, 1500.0, high)); vec3 at = normalize(o - EYEDIR * min(dot(o, EYEDIR), 0.0)); air *= mix(1.0, smoothstep(-0.22, 0.30, dot(at, sun_dir)), smoothstep(6000.0, 40000.0, alt));
		vec2 g = EYEDIR.xy / (abs(EYEDIR.z) + 0.35) * 210.0 + step(0.0, EYEDIR.z) * 57.0; float r = fract(sin(dot(floor(g), vec2(12.99, 78.23))) * 43758.5); vec2 f = fract(g) - 0.5; float star = step(0.986, r) * smoothstep(0.16, 0.03, length(f)) * fract(r * 971.0) * 0.55;
		c *= mix(vec3(1.0), vec3(0.62, 0.50, 0.38), high); c = mix(vec3(0.0075, 0.0062, 0.0056) + star * vec3(1.0, 0.92, 0.80), c, air);
	}
	if (!AT_CUBEMAP_PASS) c = grain_soft(c, finish(SCREEN_UV, TIME, 1.7778));
	COLOR = c;
}
