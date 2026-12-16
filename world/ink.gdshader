shader_type spatial;
render_mode unshaded,cull_front;
void vertex(){
	VERTEX *= 1.035;
}
void fragment(){
	ALBEDO=vec3(0.018,0.009,0.032);
}
