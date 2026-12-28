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
    float wear = vnoise(world_p.xz * 0.038);
    float p_raw = wear * 0.55 + vnoise(world_p.xz * 0.13 + 3.1) * 0.45;
    float p_mask = smoothstep(mix(0.95, 0.34, wetness), mix(1.0, 0.54, wetness), p_raw) * wetness;
    float rip = 0.0;
    if (wetness > 0.35 && p_mask > 0.05) {
        rip = sin(length(fract(world_p.xz * 0.85) - 0.5) * 30.0 - TIME * 7.5) * 0.03 * p_mask;
    }
    vec3 col = texture(albedo_tex, uv_micro).rgb * (0.86 + 0.28 * wear);
    vec3 nrm = texture(normal_tex, uv_micro).rgb;
    NORMAL_MAP = mix(nrm, vec3(0.5 + rip, 0.5 + rip, 1.0), p_mask * 0.92);
    NORMAL_MAP_DEPTH = 0.18;
    float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
    float fres = 0.025 + 0.975 * pow(1.0 - ndv, 4.5);
    float tracks = pow(abs(sin(UV.x * 12.566)), 8.0) * 0.14;
    col *= (1.0 - tracks);
    ALBEDO = col * mix(1.0, 0.42, p_mask);
    ROUGHNESS = mix(mix(0.84, 0.66, wear), 0.05, p_mask);
    METALLIC = mix(0.02, 0.24, p_mask);
    SPECULAR = mix(0.45, 0.92, p_mask);
    EMISSION = sky_col * fres * p_mask * 0.46;
}
