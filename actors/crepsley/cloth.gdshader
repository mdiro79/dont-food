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
    // Combine the packed metal mask with hue so skin and red seams stay dielectric.
    float trim = smoothstep(0.08,0.24,raw.g-raw.b)*smoothstep(.2,.48,raw.g);
    float fabric = smoothstep(0.05,0.22,raw.r-raw.g)*(1.0-trim);
    float gold = portrait ? 0.0 : max(pbr.b,trim*.68);
    METALLIC = gold;
    SPECULAR = portrait ? .32 : mix(.43,.23,fabric);
    ROUGHNESS = portrait ? clamp(pbr.g,.39,.79) : mix(mix(clamp(pbr.g,.34,.81),.84,fabric),.32,gold);
    // Grazing light on velvet, masked away from buckles and boots.
    RIM = portrait ? 0.045 : .19*fabric*(1.0-gold);
    RIM_TINT = .78;
    NORMAL_MAP = texture(normals,UV).rgb;
    NORMAL_MAP_DEPTH = portrait ? 0.66 : 0.86;
}
