shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float strength = 1.;
varying float fade;

void vertex() {
	float t = fract(TIME*INSTANCE_CUSTOM.y+INSTANCE_CUSTOM.x);
	float y = (1.-t)*INSTANCE_CUSTOM.z;
	if (INSTANCE_CUSTOM.w > .5) {
		// Low arcs of spray at the rock lip and the foot of the spring.
		y = t*(1.-t)*INSTANCE_CUSTOM.z;
		VERTEX.y *= .14;
		VERTEX.x *= 2.2;
		VERTEX.x += .31*t;
	}
	VERTEX.y += y;
	VERTEX.x += .03*y;
	fade = (1.-t*.56)*strength;
	if (INSTANCE_CUSTOM.w > .5) fade *= 3.;
	if (INSTANCE_CUSTOM.w > .9) fade = 1.;
}

void fragment() {
	ALBEDO = vec3(.79,.88,1.);
	ALPHA = fade*(1.-abs(UV.y*2.-1.))*.50;
}
