shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D sheet : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 lamps[9];
uniform bool is_house;
uniform float relief = .018;
varying vec3 light;

void vertex() {
	// Use a low mip to ignore painted grain when recessing the mortar.
	vec3 texel = textureLod(sheet,UV,2.).rgb;
	float v = dot(texel,vec3(.30,.59,.11));
	VERTEX += NORMAL * relief * (smoothstep(.20,.45,v) - .65);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	vec3 normal = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	light = vec3(.51,.60,.77) * (.95+.18*normal.y+.09*normal.z);
	for(int i=0;i<9;i++){
		vec3 d=lamps[i]-p;
		float r=dot(d,d);
		float falloff=max(0.,1.-r/35.);
		float incidence=.33+.67*max(0.,dot(normal,normalize(d)));
		light+=vec3(1.,.61,.26)*falloff*falloff*incidence*5.65/(1.9+r);
	}
	light*=COLOR.rgb;
	light*=mix(.48,1.,smoothstep(.07,.96,p.y));
}
void fragment(){
	vec3 colour=texture(sheet,UV).rgb;
	float mortar = smoothstep(.10,.43,dot(colour,vec3(.30,.59,.11)));
	ALBEDO=colour*light*mix(.85,1.03,mortar);
	if(is_house){
		vec2 pixel=UV*vec2(1344.,756.);
		float bulb=1.-smoothstep(.75,1.,length((pixel-vec2(367.,487.))/vec2(10.,14.)));
		ALBEDO+=vec3(1.,.62,.23)*bulb*smoothstep(.15,.43,colour.r);
	}
}
