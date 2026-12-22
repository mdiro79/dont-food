shader_type spatial;
varying vec3 local_point;
void vertex(){local_point=VERTEX;}
void fragment(){
	vec3 p=local_point;
	float grain=sin(45.*p.y+23.*p.x+sin(11.*p.z+3.*p.x)*2.5);
	float pores=fract(sin(dot(floor(p*95.),vec3(3.4,6.7,8.9)))*156.43);
	vec3 pigment=COLOR.rgb*(.96+.035*grain+.105*pores);
	ALBEDO=OUTPUT_IS_SRGB?pigment:pow(max(pigment,vec3(0.)),vec3(2.2));
	ROUGHNESS=.87+.08*grain;
}
