shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "arrakis.gdshaderinc"
// The lights of a whole city seen from high above the planet, once its houses are too far off to draw (scripts/ultra.gd). VERTEX: a place on the planet, UV: corner, UV2: how bright, which city.
uniform float gain = 1.0; uniform int hidden_ = -1; // the city that is drawn in full just now
varying vec3 glow; varying vec2 q;
void vertex(){
	vec3 c = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 up = normalize(mat3(MODEL_MATRIX) * VERTEX); vec3 v = CAMERA_POSITION_WORLD - c; float L = length(v); v /= L; float px = 2.0 * L / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float R = px * 1.7; float crowd = min(1.0, pow(26.0 / px, 1.35)); // from far away many of them share a pixel
	float on = haze_k.w * smoothstep(0.02, 0.12, dot(up, v)) * (int(UV2.y + 0.5) == hidden_ ? 0.0 : 1.0); vec4 a = haze(c, CAMERA_POSITION_WORLD); glow = vec3(1.0, 0.50, 0.17) * UV2.x * crowd * gain * on * (1.0 - a.a * 0.6); q = UV; if (on <= 0.0) R = 0.0;
	vec3 at = c + v * px * 10.0 + (INV_VIEW_MATRIX[0].xyz * UV.x + INV_VIEW_MATRIX[1].xyz * UV.y) * R; VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}
void fragment(){ float d = dot(q, q); if (d > 1.0) discard; float e = 1.0 - d; ALBEDO = glow * e * e; ALPHA = 1.0; }
