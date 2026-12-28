shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec2 uv_scale = vec2(1.0, 24.0);
uniform vec3 sky_col : source_color = vec3(0.62, 0.76, 0.90);
uniform float wetness : hint_range(0.0, 1.0) = 0.20;
varying vec3 world_p;

float hash21(vec2 p) { p = fract(p * vec2(127.1, 311.7)); p += dot(p, p + 41.3); return fract(p.x * p.y); }
float vnoise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    vec2 uv_micro = UV * uv_scale;
    vec2 uv_macro = world_p.xz * 0.035;
    float wear = vnoise(uv_macro);
    float p_raw = vnoise(world_p.xz * 0.045) * 0.65 + vnoise(world_p.xz * 0.14) * 0.35;
    float p_mask = smoothstep(mix(0.95, 0.36, wetness), mix(1.0, 0.56, wetness), p_raw) * wetness;
    float rip = sin(length(fract(world_p.xz * 0.9) - 0.5) * 32.0 - TIME * 7.5) * 0.025 * p_mask * wetness;
    vec3 col = texture(albedo_tex, uv_micro).rgb * (0.85 + 0.30 * wear);
    vec3 nrm = texture(normal_tex, uv_micro).rgb;
    NORMAL_MAP = mix(nrm, vec3(0.5 + rip, 0.5 + rip, 1.0), p_mask * 0.9);
    NORMAL_MAP_DEPTH = 0.16;
    float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
    float fres = 0.02 + 0.98 * pow(1.0 - ndv, 5.0);
    float grain = vnoise(world_p.xz * 38.0) - 0.5;
    float crack = 1.0 - smoothstep(0.0, 0.018, abs(vnoise(world_p.xz * 0.55) - 0.5) + vnoise(world_p.xz * 3.0) * 0.012);
    float patch_d = smoothstep(0.62, 0.68, vnoise(world_p.xz * 0.11 + 7.0));
    float tracks = pow(abs(sin(UV.x * 12.566)), 8.0) * 0.12;
    col *= (1.0 + grain * 0.45) * (1.0 - crack * 0.45) * (1.0 - patch_d * 0.18) * (1.0 - tracks);
    ALBEDO = col * mix(1.0, 0.48, p_mask);
    ROUGHNESS = mix(mix(0.84, 0.68, wear), 0.06, p_mask);
    METALLIC = mix(0.02, 0.20, p_mask);
    SPECULAR = mix(0.45, 0.88, p_mask);
    EMISSION = sky_col * fres * p_mask * 0.38;
}
