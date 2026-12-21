shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D plan : source_color, filter_linear;
uniform float fold_depth;
varying float shade;
void vertex() {
	// Alternate the creases and keep both grip edges on the hand plane.
	float crease = 1.0 - abs(fract(UV.x * 4.0) * 2.0 - 1.0);
	VERTEX.z -= fold_depth * crease;
	shade = 1.0 - 2.5 * fold_depth * crease;
}
void fragment() {
	ALBEDO = texture(plan, UV).rgb * shade;
}
