shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool ground = false;
uniform bool bark = false;
uniform float rain = 1.0;
varying vec3 world;
varying vec3 axis;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	axis = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 weights = pow(abs(axis),vec3(4.));
	weights /= dot(weights,vec3(1.));
	vec3 p = world * .34;
	if (bark) { p *= vec3(3.,.25,3.); }
	float value = dot(weights,vec3(texture(grain,p.zy).r,texture(grain,p.xz).r,texture(grain,p.xy).r));
	float patchiness = texture(grain,world.xz*.067+world.y*.08).r;
	float wet = smoothstep(.555,.63,patchiness + .065*(value-.5));
	vec3 color;
	if (ground) {
		float shore = 1.-smoothstep(-1.65,-.65,world.y);
		float trail = smoothstep(.28,.65,COLOR.r + (value-.5)*.8);
		vec3 moss = mix(vec3(.12,.17,.086),vec3(.38,.41,.18),COLOR.b);
		vec3 mud = mix(vec3(.34,.257,.197),vec3(.59,.48,.37),COLOR.b);
		color = mix(moss,mud,trail);
		color = mix(color,vec3(.31,.30,.25),shore);
		color *= 1.-.56*COLOR.g;
		wet *= max(shore,trail)*(1.-COLOR.g)*rain;
		color = mix(color,vec3(.50,.57,.60),wet*.42);
		ROUGHNESS = mix(.94,.56,wet);
		SPECULAR = mix(.06,.21,wet);
	} else {
		float moss = smoothstep(.45,.82,axis.y + 1.35*(patchiness-.51) + .52*(value-.5));
		color = mix(COLOR.rgb,vec3(.23,.282,.112),moss*.87);
		color *= (.78+.22*axis.y) * (.78+.28*smoothstep(.28,.65,patchiness));
		ROUGHNESS = mix(.86,.61,wet*rain);
		SPECULAR = .21;
	}
	color *= clamp(.49+value*.70+.34*patchiness,.48,1.28);
	float rim = abs(dot(NORMAL,VIEW));
	if (!ground) { color *= .63+.37*smoothstep(.04,.3,rim); }
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color,vec3(2.2));
}
