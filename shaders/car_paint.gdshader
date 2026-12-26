shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 base_col : source_color = vec3(0.04, 0.19, 0.48);
uniform vec3 flake_col : source_color = vec3(0.14, 0.42, 0.88);
uniform vec3 sky_top : source_color = vec3(0.16, 0.42, 0.78);
uniform vec3 sky_hor : source_color = vec3(0.70, 0.82, 0.92);
uniform vec3 ground_bounce : source_color = vec3(0.24, 0.20, 0.15);
varying vec3 local_p;

float hash21(vec2 p) {
    p = fract(p * vec2(234.34, 435.345));
    p += dot(p, p + 34.23);
    return fract(p.x * p.y);
}

void vertex() {
    local_p = VERTEX;
}

void fragment() {
    vec2 fuv = local_p.xz * 48.0 + local_p.xy * 26.0;
    float flake = smoothstep(0.86, 0.99, hash21(floor(fuv * 4.0)));
    float peel_x = sin(local_p.x * 190.0 + local_p.z * 140.0) * 0.015;
    float peel_y = cos(local_p.z * 210.0 - local_p.y * 160.0) * 0.015;
    NORMAL_MAP = vec3(0.5 + peel_x + (flake - 0.5) * 0.04, 0.5 + peel_y, 1.0);
    NORMAL_MAP_DEPTH = 0.22;
    float grime = (1.0 - smoothstep(0.20, 0.44, local_p.y)) * (0.45 + 0.55 * hash21(floor(local_p.xz * 22.0)));
    vec3 paint = mix(base_col, flake_col, flake * 0.55);
    ALBEDO = COLOR.rgb * mix(paint, vec3(0.18, 0.16, 0.14), grime * 0.65);
    METALLIC = mix(0.88, 0.15, grime);
    ROUGHNESS = mix(0.14, 0.82, grime);
    SPECULAR = 0.5;
    CLEARCOAT = 1.0 - grime * 0.85;
    CLEARCOAT_ROUGHNESS = 0.05;
    float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
    float fres = 0.04 + 0.96 * pow(1.0 - ndv, 5.0);
    vec3 refl_w = reflect(-VIEW, NORMAL);
    vec3 refl_env = mix(ground_bounce, mix(sky_hor, sky_top, clamp(refl_w.y, 0.0, 1.0)), smoothstep(-0.15, 0.25, refl_w.y));
    float up_b = clamp(-NORMAL.y * 0.5 + 0.5, 0.0, 1.0);
    EMISSION = refl_env * fres * 0.36 * (1.0 - grime) + ground_bounce * up_b * 0.05;
}
