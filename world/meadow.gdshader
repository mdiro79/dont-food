shader_type spatial;
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 season_tint : source_color;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=wp.xz;
	float grain=texture(dirt,p*.37).r;
	float patch=texture(dirt,p*.042+grain*.08).r;
	float trail=abs(p.x-clamp((-p.y-174.)*.61,0.,13.)-sin(p.y*.35)*.58);
	float path=(1.-smoothstep(1.05,2.38,trail+grain*.74))*step(p.y,-158.);
	float local=1.-smoothstep(0.,2.,length(p-vec2(13.,-194.)));
	vec3 grass=season_tint*(.61+grain*.66+patch*.49);
	ALBEDO=mix(grass,vec3(.43,.328,.216)*(.61+grain*.82),max(path,local));
	ROUGHNESS=.96;
}
