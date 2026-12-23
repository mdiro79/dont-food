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
		VERTEX.y *= .11;
		VERTEX.x *= 1.5;
		VERTEX.x += .31*t;
	}
	VERTEX.y += y;
	VERTEX.x += .03*y;
	fade = (1.-t*.56)*strength;
	if (INSTANCE_CUSTOM.w > .5) fade *= 1.85;
	if (INSTANCE_CUSTOM.w > .9) fade = 1.;
}

void fragment() {
	ALBEDO = vec3(.79,.88,1.);
	vec2 uv = UV*2.-1.;
	ALPHA = fade*(1.-smoothstep(.0,1.,dot(uv,uv)))*.57;
}
