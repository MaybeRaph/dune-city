shader_type spatial;
render_mode unshaded;
#include "arrakis.gdshaderinc"
// Buildings as the sun sees them: shape only, folding away in step with the visible ones.
void vertex(){ VERTEX += CUSTOM0.xyz * folding(vec3(INSTANCE_CUSTOM.y, 20.0, INSTANCE_CUSTOM.z), INSTANCE_CUSTOM.w); }
void fragment(){ ALBEDO = vec3(0.0); }
