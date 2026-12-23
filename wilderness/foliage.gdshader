shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D sheet : filter_linear_mipmap,repeat_disable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float wind = sin(TIME*1.7+world.z*.7+world.x*.63);
	VERTEX.x += .045*wind*UV2.y;
}

void fragment() {
	if (length(VERTEX)<1.9) discard;
	vec3 ink = texture(sheet,UV).rgb;
	float paper = min(ink.b,ink.r);
	if (paper>.345 || ink.g<ink.r*.98) discard;
	vec3 leaf = ink * vec3(.84,.86,.87) + vec3(.015,.045,.055);
	leaf *= COLOR.rgb * (.62+.52*UV2.y);
	ALBEDO = OUTPUT_IS_SRGB ? leaf : pow(leaf,vec3(2.2));
}
