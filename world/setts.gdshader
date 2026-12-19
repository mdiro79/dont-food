shader_type spatial;
render_mode unshaded, world_vertex_coords;

uniform sampler2D cobbles : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 span;
uniform vec2 origin;
uniform vec3 lamps[9];
uniform vec3 walker;
uniform float lighting : hint_range(0.0, 1.0) = 1.0;
varying vec3 illumination;
varying vec3 paving_position;

void vertex() {
	UV = (VERTEX.xz - origin) / span + 0.5;
	// Mip 2 filters individual dust grains before estimating the joints.
	vec3 texel = textureLod(cobbles, UV, 2.0).rgb;
	vec3 srgb = OUTPUT_IS_SRGB ? texel : pow(texel, vec3(1.0/2.2));
	float top = smoothstep(0.235, 0.4, dot(srgb, vec3(.299,.587,.114)));
	VERTEX.y = mix(-.014, .001, top);

	paving_position = VERTEX;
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
	// Estimate stone normals in metres, sharing the displacement texture.
	vec3 stone = texture(cobbles, UV).rgb;
	vec2 step_uv = 0.008 / span;
	vec3 dx = texture(cobbles, UV + vec2(step_uv.x,0.)).rgb;
	vec3 dz = texture(cobbles, UV + vec2(0.,step_uv.y)).rgb;
	vec3 luma = vec3(.299,.587,.114);
	vec2 slope = vec2(dot(dx-stone,luma),dot(dz-stone,luma));
	vec3 normal = normalize(vec3(-slope.x, .58, -slope.y));
	vec3 eye = normalize(CAMERA_POSITION_WORLD-paving_position);
	float sheen = 0.;
	float shadow = 0.;
	for (int i=0; i<9; i++) {
		vec3 ray = lamps[i]-paving_position;
		float fade = max(0.,1.-dot(ray,ray)/82.);
		// Project a broad body shadow away from each nearby lantern.
		vec2 cast = normalize(walker.xz-lamps[i].xz);
		vec2 offset = paving_position.xz-walker.xz;
		float along = dot(offset,cast);
		float across = abs(dot(offset,vec2(-cast.y,cast.x)));
		float width = .20+.14*max(along,0.);
		float silhouette = (1.-smoothstep(.0,width,across))*smoothstep(-.2,.12,along);
		shadow += silhouette*(1.-smoothstep(.35,1.9,along))*fade*fade;
		vec3 halfway = normalize(normalize(ray)+eye);
		sheen += fade*fade*pow(max(0.,dot(normal,halfway)),32.);
	}
	float joint = smoothstep(.16,.42,dot(stone,luma));
	float relief = mix(.82,1.,joint) + .24*normal.z;
	vec3 reflected = vec3(1.,.61,.28)*sheen*.32*joint;
	ALBEDO = stone * illumination * mix(1.,relief,lighting) + reflected*lighting;
	ALBEDO *= 1.-.56*min(shadow,1.)*lighting*(1.-smoothstep(.05,.7,walker.y));
}
