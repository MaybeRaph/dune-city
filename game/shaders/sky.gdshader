shader_type sky;
#include "arrakis.gdshaderinc"
uniform vec3 top = vec3(0.6); uniform vec3 horizon = vec3(0.85); uniform vec3 sun_col = vec3(1.0); uniform float disc = 0.0; uniform vec3 sdir = vec3(0.0, 1.0, 0.0);
void sky(){
	float y = max(EYEDIR.y, 0.0); vec3 c = mix(horizon, top, 1.0 - exp(-y * 3.2));
	float d = max(dot(EYEDIR, sdir), 0.0); c += sun_col * (pow(d, 8.0) * 0.10 + pow(d, 90.0) * 0.18) + sun_col * smoothstep(0.99985, 0.99992, d) * disc;
	if (!AT_CUBEMAP_PASS) c = grain_soft(c, finish(SCREEN_UV, TIME, 1.7778));
	COLOR = c;
}
