shader_type sky;
uniform float daylight = .8;
uniform float storm = 0.;
uniform vec3 sun_axis=vec3(.56,.55,-.56);
float hash(vec2 p){
	vec3 a=fract(vec3(p.xyx)*.1031);
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise2(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void sky(){
	float up=max(EYEDIR.y,0.);
	vec3 low=mix(vec3(.065,.098,.172),vec3(.93,.79,.64),daylight);
	vec3 high=mix(vec3(.012,.029,.087),vec3(.16,.42,.71),daylight);
	vec3 base=mix(low,high,smoothstep(0.,.78,pow(up,.68)));
	vec2 q=EYEDIR.xz/(up+.11)*1.25;
	float f=0.;
	for(int k=0;k<5;k++){f+=noise2(q)*(.52/exp2(float(k)));q=mat2(vec2(1.62,1.2),vec2(-1.2,1.62))*q;}
	float cloud=smoothstep(.48-.19*storm,.76,f)*smoothstep(.0,.15,up);
	vec3 c=mix(base,mix(vec3(.12,.16,.25),vec3(1.,.945,.862),daylight),cloud*.9);
	float sun=max(dot(EYEDIR,normalize(sun_axis)),0.);
	c+=daylight*vec3(1.,.73,.45)*(.24*pow(sun,18.)+.5*pow(sun,380.)+smoothstep(.99945,.9998,sun));
	COLOR=mix(c,vec3(.28,.35,.45)*(.44+.56*daylight),storm*.65);
}
