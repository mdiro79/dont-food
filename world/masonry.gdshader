shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 pos;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void vertex(){
	pos=VERTEX;
}
void fragment(){
	vec3 n=abs(normalize(cross(dFdx(pos),dFdy(pos))));
	vec2 uv=n.y>.6?pos.xz:(n.x>.6?pos.zy:pos.xy);
	float blot=texture(grain,uv*.45).r;
	float brush=texture(grain,uv*vec2(1.7,3.)).r;
	float fleck=texture(grain,uv*5.).r;
	ALBEDO=COLOR.rgb*(.68+.36*blot+.22*brush+.08*fleck);
}
