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
	vec2 e=abs(UV-.5)*2.;
	float edge=pow(pow(e.x,6.)+pow(e.y,6.),.16667)+(brush-.5)*.11;
	float wear=smoothstep(.81,.96,edge);
	float lip=1.+wear*(.12+.32*(UV.y-UV.x))-.47*smoothstep(.94,1.03,edge);
	ALBEDO=COLOR.rgb*lip*(.76+.29*blot+.14*brush+.05*fleck);
	if(UV2.x>5.5){
		float gravel=smoothstep(.57,.72,texture(grain,pos.xz*7.).r);
		vec2 cell=pos.xz*39.;
		vec2 point=fract(cell)-.5;
		float hash=fract(sin(dot(floor(cell),vec2(17.31,5.87)))*416.7);
		point+=.29*(fract(hash*vec2(13.71,21.32))-.5);
		float pebble=length(point*vec2(1.,.73+.6*hash))-.35*hash;
		float rock=(1.-smoothstep(-.05,.05,pebble))*smoothstep(.46,.79,hash);
		float bed=.93+.48*fleck+.33*gravel;
		bed+=rock*(.89-point.y*1.6-point.x);
		ALBEDO=COLOR.rgb*vec3(1.25,1.16,.94)*bed;
	} else if(UV2.x>4.5){
		ALBEDO=mix(COLOR.rgb,vec3(dot(COLOR.rgb,vec3(.33))),.45)*vec3(1.12,1.04,.92)*(.83+.42*brush);
	} else if(UV2.x>3.5){
		float seed=UV2.y;
		vec2 q=UV;
		if(seed>.5) q.x=1.-q.x;
		if(fract(seed*9.)>.5) q.y=1.-q.y;
		float slope=.45+.94*fract(seed*17.);
		float kink=fract(seed*71.)-.5;
		float line=q.x+slope*q.y-.54+.35*fract(seed*7.)+.15*(blot-.5)
			+.047*(brush-.5)+.011*(fleck-.5)+kink*abs(q.y-.24);
		float aa=max(.003,fwidth(line)*.6);
		float split=step(.66,fract(seed*3.))*max(0.,1.-aa*8.);
		float width=.004+.018*(1.-smoothstep(.03,.35,min(q.x,q.y)));
		float crack=1.-smoothstep(width,width+aa,abs(line));
		float ridge=1.-smoothstep(.007,.009+aa,abs(line-width-.007));
		vec2 margin=min(UV,1.-UV)*vec2(1.43,1.);
		float border=min(margin.x,margin.y)+.043*(brush-.5)+.011*(fleck-.5);
		float rim=1.+.33*(1.-smoothstep(.0,.031,abs(border-.081)))*smoothstep(.32,.68,blot);
		vec2 stroke=pos.xz*mat2(vec2(1.,-.51),vec2(.48,1.))*vec2(.71,1.6);
		float wash=texture(grain,stroke+brush*.015).r;
		float paint=.80+.15*floor(wash*6.)/6.+.15*blot+.08*fleck;
		paint+=.052*smoothstep(.48,.52,wash)-.071*smoothstep(.53,.56,brush);
		paint-=.16*smoothstep(.71,.81,fleck);
		ALBEDO=COLOR.rgb*paint*rim*(1.+split*(.32*ridge-.65*crack));
	}
	else if(UV2.x>2.5){ ALBEDO=COLOR.rgb*(.82+.45*(1.-edge)); }
	else if(UV2.x>1.5){ ALBEDO=COLOR.rgb*(.77+.65*wear)+vec3(.11,.095,.075)*wear; }
	else if(UV2.x>.5){
		float ring=texture(grain,pos.zy*vec2(4.,.23)+.032*blot).r;
		ALBEDO=COLOR.rgb*lip*(.5+.64*ring+.15*sin(pos.z*163.+ring*6.));
	}
}
