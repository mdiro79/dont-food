shader_type spatial;
render_mode unshaded, world_vertex_coords;

uniform sampler2D cobbles : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 span;
uniform vec2 origin;
uniform vec3 lamps[9];
uniform float lighting : hint_range(0.0, 1.0) = 1.0;
varying vec3 illumination;

void vertex() {
	UV = (VERTEX.xz - origin) / span + 0.5;
	// Mip 2 filters individual dust grains before estimating the joints.
	vec3 texel = textureLod(cobbles, UV, 2.0).rgb;
	vec3 srgb = OUTPUT_IS_SRGB ? texel : pow(texel, vec3(1.0/2.2));
	float top = smoothstep(0.235, 0.4, dot(srgb, vec3(.299,.587,.114)));
	VERTEX.y = mix(-.014, .001, top);

	vec3 light = vec3(.60,.68,.80);
	for (int i=0; i<9; i++) {
		vec3 d = lamps[i] - VERTEX;
		float r2 = dot(d,d);
		float falloff = max(0.,1.-r2/44.);
		light += vec3(1.,.62,.28)*falloff*falloff*8./(1.+r2);
	}
	float curb = smoothstep(2.46, 2.82, abs(VERTEX.x));
	illumination = mix(vec3(1.), light*(1.-.30*curb), lighting);
}

void fragment() {
	ALBEDO = texture(cobbles, UV).rgb * illumination;
}
