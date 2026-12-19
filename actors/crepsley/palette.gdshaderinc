// Atlas samples in display space. Keep the warm trims distinct from dark leather.
vec3 tailored_color(vec3 c, bool portrait) {
    float luma = dot(c,vec3(0.30,0.55,0.15));
    float warm = smoothstep(0.09,0.36,c.r-c.g);
    vec3 neutral = mix(c,vec3(luma),portrait ? 0.13 : 0.21);
    vec3 lift = portrait ? vec3(0.089,0.163,0.155) : mix(vec3(0.03,0.079,0.054),vec3(0.071,0.123,0.071),warm);
    return clamp(neutral+lift*(1.0-smoothstep(0.66,1.0,luma)),vec3(0.0),vec3(1.0));
}
