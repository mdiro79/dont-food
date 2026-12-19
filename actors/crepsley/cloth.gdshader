shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "palette.gdshaderinc"
uniform sampler2D atlas : filter_linear_mipmap_anisotropic;
uniform sampler2D normals : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D surface : filter_linear_mipmap_anisotropic;
uniform bool portrait = false;
void fragment() {
    vec3 raw = texture(atlas, UV).rgb;
    vec3 c = tailored_color(raw, portrait);
    ALBEDO = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
    vec3 pbr = texture(surface, UV).rgb;
    float trim = smoothstep(0.12,0.32,raw.g-raw.b);
    float fabric = smoothstep(0.05,0.22,raw.r-raw.g)*(1.0-trim);
    METALLIC = portrait ? 0.0 : pbr.b*trim;
    ROUGHNESS = portrait ? clamp(pbr.g,0.53,0.83) : mix(clamp(pbr.g,0.34,0.81),0.86,fabric);
    NORMAL_MAP = texture(normals,UV).rgb;
    NORMAL_MAP_DEPTH = portrait ? 0.54 : 0.75;
}
