shader_type spatial;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=world_p.xz;
	float a=sin(dot(p,vec2(4.,12.))+TIME*2.7+sin(p.x*3.1+TIME));
	float b=cos(dot(p,vec2(-7.,9.))+TIME*1.6);
	float c=sin(38.*p.y+TIME*9.+a);
	float crest=smoothstep(.72,1.,.5*(a+b));
	ALBEDO=mix(vec3(.12,.32,.38),vec3(.39,.66,.68),.46+.21*a+.16*b+.10*c);
	EMISSION=vec3(.18,.26,.29)*crest;
	ROUGHNESS=.21;
	SPECULAR=.68;
	NORMAL=normalize(NORMAL + vec3(.12*a,.05*c,.09*b));
}
