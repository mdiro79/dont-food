shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform bool cascade;
uniform bool pool;
uniform float flow = 1.;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float time = TIME*flow;
	if (cascade) {
		float center = .5+.072*sin(UV.y*4.+time*1.6)+.025*sin(UV.y*17.+time*4.);
		float width = .20+.34*UV.y;
		float fringe = 1.-smoothstep(.42*width,width,abs(UV.x-center));
		vec2 uv = UV * vec2(2.6,.59) - vec2(.0,time*.81);
		float fall = texture(grain,uv).r;
		float stream = smoothstep(.40,.66,fall)*fringe;
		ALBEDO = mix(vec3(.26,.43,.52),vec3(.85,.96,1.),stream);
		ALPHA = fringe*(.33+.63*stream)*smoothstep(.0,.13,UV.y);
	} else {
		float surface = texture(grain,p*vec2(.31,1.14)-vec2(time*.31,.0)).r;
		float wake = texture(grain,p*vec2(.39,.8)+vec2(-time*.21,time*.14)).r;
		float longitudinal = sin(p.x*3.2-time*3.4+sin(p.y*6.));
		float wave = sin(29.*p.y+longitudinal+time*1.8+wake*3.);
		float crest = smoothstep(.77,1.0, wave)*smoothstep(.48,.62,surface*.53+wake*.47);
		vec3 water = mix(vec3(.11,.29,.26),vec3(.39,.62,.65),wake+.11*longitudinal);
		float glint = pow(1.-abs(dot(NORMAL,VIEW)),3.);
		ALBEDO = mix(water, vec3(.8,.92,1.), clamp(.65*crest+.7*glint,0.,1.));
		float bank = pool ? 1.-smoothstep(.32,.44,length(UV-.5)+.058*(wake-.5)) : 1.;
		ALPHA = bank*(.61+crest*.36);
	}
}
