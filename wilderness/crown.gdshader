shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D leaves : filter_linear_mipmap;
varying vec3 local;
varying vec3 facing;

void vertex() {
	local = VERTEX;
	facing = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.x += .048*COLOR.b*sin(world.z*.75+TIME*1.3+world.x*.53);
}

void fragment() {
	// Keep the space between the spring arm and Larten free of overhanging boughs.
	if (length(VERTEX) < 3.2) discard;
	vec2 uv = fract(vec2(local.x+.6*local.z,local.y+.32*local.z)*1.13);
	vec3 detail = texture(leaves,vec2(.093,.213)+uv*vec2(.098,.075)).rgb;
	float sun = clamp(.48+.48*dot(facing,normalize(vec3(-.4,.85,.4))),0.,1.);
	float ramp = .23+.49*sun+.34*COLOR.b;
	vec3 shade = mix(vec3(.061,.108,.073),vec3(.066,.133,.125),COLOR.g);
	vec3 light = mix(vec3(.243,.333,.157),vec3(.165,.249,.206),COLOR.g);
	vec3 color = mix(shade,light,smoothstep(.32,1.09,ramp)) * (COLOR.r/.7);
	color *= clamp(.38+1.78*detail.g,.47,1.40);
	float clusters = texture(leaves,vec2(.085,.209)+fract(local.zy*.72+local.x*.37)*vec2(.106,.09)).g;
	color *= .72+.43*smoothstep(.15,.43,clusters);
	color *= .72+.28*smoothstep(.03,.34,abs(dot(VIEW,NORMAL)));
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color,vec3(2.2));
}
