shader_type spatial;
render_mode unshaded;
uniform vec4 pigment : source_color;
uniform float daylight = 1.0;
varying float shade;
void vertex(){
	vec3 n=normalize(MODEL_NORMAL_MATRIX * NORMAL);
	float l=dot(n,normalize(vec3(-0.65,0.9,-0.3)));
	shade=l>0.38?1.0:(l>0.0?0.76:0.54);
}
void fragment(){
	vec3 c=pigment.rgb*(pigment.g>0.6 && pigment.r>0.27?1.0:shade) + vec3(0.012,0.006,0.025);
	float haze=smoothstep(12.0,66.0,-VERTEX.z);
	ALBEDO=mix(c,vec3(0.39,0.24,0.43),haze*0.88) * mix(vec3(0.34,0.42,0.70),vec3(1.0),daylight);
}
