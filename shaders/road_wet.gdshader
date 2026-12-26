shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec2 uv_scale = vec2(1.0, 24.0);
uniform vec3 sky_col : source_color = vec3(0.62, 0.76, 0.90);
varying vec3 world_p;

float hash21(vec2 p) {
    p = fract(p * vec2(127.1, 311.7));
    p += dot(p, p + 41.3);
    return fract(p.x * p.y);
}

float vnoise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
    world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec2 uv = UV * uv_scale;
    float p_mask = smoothstep(0.56, 0.74, vnoise(world_p.xz * 0.042) * 0.7 + vnoise(world_p.xz * 0.13) * 0.3);
    vec2 flow = vec2(sin(world_p.z * 0.4 + TIME * 0.9), cos(world_p.x * 0.4 + TIME * 0.7)) * 0.004 * p_mask;
    vec3 col = texture(albedo_tex, uv + flow).rgb;
    vec3 nrm = texture(normal_tex, uv).rgb;
    NORMAL_MAP = mix(nrm, vec3(0.5, 0.5, 1.0), p_mask * 0.88);
    NORMAL_MAP_DEPTH = 0.8;
    float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
    float f0 = 0.02;
    float fres = f0 + (1.0 - f0) * pow(1.0 - ndv, 5.0);
    ALBEDO = col * mix(1.0, 0.52, p_mask);
    ROUGHNESS = mix(0.82, 0.08, p_mask);
    METALLIC = mix(0.02, 0.18, p_mask);
    SPECULAR = mix(0.45, 0.85, p_mask);
    EMISSION = sky_col * fres * p_mask * 0.42;
}
