shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "arrakis.gdshaderinc"
// A lit window as a point of light (scripts/lamps.gd): never smaller than the screen can show, so a city keeps its lights however far away it is.
uniform float gain = 1.0; uniform float floor_ = 0.62;
varying vec3 glow; varying vec2 q; varying float near_;
void vertex(){
	vec3 c = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL); vec3 t = n.y > 0.8 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x) + vec3(0.0001, 0.0, 0.0));
	float r = fract(sin(dot(floor(vec3(dot(c, t) / 3.1, c.y / 6.0, dot(c, n) / 5.0)), vec3(12.99, 78.23, 37.72))) * 43758.5); float lamp = step(UV2.y, r) * (0.35 + 1.1 * fract(r * 37.0)) * haze_k.w;
	vec3 v = CAMERA_POSITION_WORLD - c; float L = length(v); v /= L; float px = 2.0 * L / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y); float w = sqrt(UV2.x); near_ = smoothstep(1.2, 5.0, w / px); // 1: the window itself can be seen
	float R = max(w * mix(0.8, 1.7, near_), px * 2.1); float give = UV2.x * max(dot(n, v), 0.0) / (R * R * 0.9); give = mix(pow(give, floor_), give * 0.10, near_); float face = smoothstep(-0.02, 0.16, dot(n, v));
	vec4 a = haze(c, CAMERA_POSITION_WORLD); glow = vec3(1.0, 0.50, 0.17) * lamp * give * face * gain * (1.0 - a.a); q = UV; if (lamp * face <= 0.0) R = 0.0;
	vec3 right = INV_VIEW_MATRIX[0].xyz; vec3 up = INV_VIEW_MATRIX[1].xyz; vec3 at = c + n * 0.15 + v * (R * 0.9 + 0.3) + (right * UV.x + up * UV.y) * R; VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}
void fragment(){ float d = dot(q, q); if (d > 1.0) discard; float e = 1.0 - d; ALBEDO = glow * mix(e * e * 1.5, e * e * e, near_); ALPHA = 1.0; }
