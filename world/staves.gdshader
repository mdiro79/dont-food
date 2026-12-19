shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	vec3 wood = COLOR.rgb;
	float band = 1.0-smoothstep(.04,.12,wood.r-wood.b);
	float angle = atan(local.z,local.x+.00001);
	float slat = angle*2.546479;
	float t = fract(slat);
	float seam = smoothstep(.0,.038,min(t,1.-t));
	float fiber = sin(angle*154.+sin(local.y*9.+angle*11.)*1.6);
	float endgrain = sin(length(local.xz)*165.+sin(6.*angle));
	float grain = mix(fiber,endgrain,smoothstep(.44,.45,abs(local.y)));
	float fade = 1.-smoothstep(.12,.48,fwidth(slat));
	float detail = mix(1.,(.94+.08*grain)*(.62+.38*seam),fade);
	ALBEDO = mix(wood*detail,wood*1.14,band);
	METALLIC = band*.76;
	ROUGHNESS = mix(.83,.39,band);
}
