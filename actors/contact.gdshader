shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
    vec2 p = (UV - vec2(.5))*2.;
    float d = dot(p,p);
    float occlusion = 1. - smoothstep(.08,1.,d);
    ALBEDO = vec3(.022,.012,.021);
    ALPHA = .61*occlusion*occlusion;
}
