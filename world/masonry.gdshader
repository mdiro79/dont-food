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
		ALBEDO=COLOR.rgb*vec3(1.29,1.08,.88)*(.8+.55*fleck+gravel);
	} else if(UV2.x>4.5){
		ALBEDO=COLOR.rgb*(.82+.34*brush);
	} else if(UV2.x>3.5){
		float seed=UV2.y;
		vec2 q=UV;
		if(seed>.5) q.x=1.-q.x;
		float line=q.x+(.35+.84*fract(seed*17.))*q.y-.63+.36*fract(seed*7.)+.14*(blot-.5)+.075*(brush-.5)+.013*(fleck-.5)+.21*abs(q.y-.37);
		float aa=max(.004,fwidth(line));
		float split=step(.73,fract(seed*3.))*max(0.,1.-aa*9.);
		float crack=1.-smoothstep(.004,.006+aa,abs(line));
		float ridge=1.-smoothstep(.005,.007+aa,abs(line-.017));
		float rim=1.+.39*smoothstep(.78,.93,edge)-.38*smoothstep(.93,1.,edge);
		float paint=.68+.31*floor(brush*5.)/5.+.29*blot+.12*fleck;
		ALBEDO=COLOR.rgb*paint*rim*(1.+split*(.32*ridge-.65*crack));
	}
	else if(UV2.x>2.5){ ALBEDO=COLOR.rgb*(.82+.45*(1.-edge)); }
	else if(UV2.x>1.5){ ALBEDO=COLOR.rgb*(.77+.65*wear)+vec3(.11,.095,.075)*wear; }
	else if(UV2.x>.5){
		float ring=texture(grain,pos.zy*vec2(4.,.23)+.032*blot).r;
		ALBEDO=COLOR.rgb*lip*(.5+.64*ring+.15*sin(pos.z*163.+ring*6.));
	}
}
