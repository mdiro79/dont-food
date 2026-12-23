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

float noise_at(vec2 p) {
	vec2 cell = floor(p);
	vec2 t = smoothstep(vec2(0.), vec2(1.),fract(p));
	vec4 corners = dot(cell, vec2(127.1,311.7)) + vec4(0.,127.1,311.7,438.8);
	vec4 values = fract(sin(corners)*43758.5453);
	return mix(mix(values.x,values.y,t.x),mix(values.z,values.w,t.x),t.y);
}

void fragment() {
	vec3 weights = pow(abs(axis),vec3(4.));
	weights /= dot(weights,vec3(1.));
	vec3 p = world * .34;
	if (bark) { p *= vec3(3.,.25,3.); }
	float value = dot(weights,vec3(texture(grain,p.zy).r,texture(grain,p.xz).r,texture(grain,p.xy).r));
	float patchiness = textureLod(grain,world.xz*.075+world.y*.08,4.).r;
	float cloud = textureLod(grain,world.xz*.21+world.y*.19,3.).r;
	float basin = noise_at(world.xz*1.04)*.69 + noise_at(world.xz*3.22)*.31;
	float wet = smoothstep(.54,.74,basin + .24*(value-.5)+.28*(cloud-.5));
	float speckle = texture(grain,world.xz*.78+world.y*.34).r;
	vec3 color;
	if (ground) {
		float shore = 1.-smoothstep(-1.65,-.65,world.y);
		float trail = smoothstep(.28,.65,COLOR.r + (value-.5)*.8);
		vec3 moss = mix(vec3(.12,.17,.086),vec3(.314,.358,.185),COLOR.b);
		vec3 mud = mix(vec3(.34,.257,.197),vec3(.51,.42,.335),COLOR.b);
		color = mix(moss,mud,trail);
		color = mix(color,vec3(.31,.30,.25),shore);
		color *= (.56+.73*speckle)*COLOR.a * (1.-.38*COLOR.g);
		wet *= max(shore,trail)*(1.-COLOR.g)*rain;
		color = mix(color,vec3(.50,.57,.60),wet*.54);
		ROUGHNESS = mix(.94,.56,wet);
		SPECULAR = mix(.028,.095,wet);
	} else {
		float moss = smoothstep(.45,.82,axis.y + 1.8*(patchiness-.51) + .67*(value-.5));
		color = mix(COLOR.rgb,vec3(.245,.29,.12),moss*.87);
		if (bark) {
			float groove = noise_at(vec2(world.x*19.+world.z*15.+cloud*4.,world.y*1.6));
			color = mix(COLOR.rgb,vec3(.205,.246,.132),moss*.52);
			color *= .74+.36*groove;
		}
		color *= (.78+.22*axis.y) * (.78+.28*smoothstep(.28,.65,patchiness));
		ROUGHNESS = mix(.86,.61,wet*rain);
		SPECULAR = .095;
		if (!bark) {
			float seam = sin(world.y*8.+world.x*.55+world.z*.37+cloud*3.);
			color *= .68+.56*speckle+.24*cloud-.18*smoothstep(.88,1.,seam)*(1.-abs(axis.y));
		}
	}
	color *= clamp(.40+value*.48+.45*patchiness+.19*cloud,.48,1.28);
	float rim = abs(dot(NORMAL,VIEW));
	if (!ground) { color *= .63+.37*smoothstep(.04,.3,rim); }
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color,vec3(2.2));
}
