shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 vehicle_color : source_color = vec3(0.04, 0.19, 0.48);
uniform float metallic_amount : hint_range(0.0, 1.0) = 0.86;
uniform float wetness : hint_range(0.0, 1.0) = 0.15;
uniform vec3 sky_top : source_color = vec3(0.16, 0.42, 0.78);
uniform vec3 sky_hor : source_color = vec3(0.70, 0.82, 0.92);
uniform float sky_lum : hint_range(0.05, 1.5) = 1.0;
varying vec3 local_p;

float hash21(vec2 p) {
    p = fract(p * vec2(234.34, 435.345)); p += dot(p, p + 34.23); return fract(p.x * p.y);
}
void vertex() { local_p = VERTEX; }
void fragment() {
    vec2 fuv = local_p.xz * 52.0 + local_p.xy * 28.0;
    float flake = smoothstep(0.87, 0.99, hash21(floor(fuv * 4.0)));
    float peel_x = sin(local_p.x * 185.0 + local_p.z * 135.0) * 0.008;
    float peel_y = cos(local_p.z * 195.0 - local_p.y * 155.0) * 0.008;
    NORMAL_MAP = vec3(0.5 + peel_x + (flake - 0.5) * 0.025, 0.5 + peel_y, 1.0);
    NORMAL_MAP_DEPTH = 0.08;
    float grime = (1.0 - smoothstep(0.18, 0.42, local_p.y)) * (0.40 + 0.60 * hash21(floor(local_p.xz * 22.0)));
    float streak = wetness * smoothstep(0.88, 0.99, hash21(vec2(floor(local_p.z * 28.0), floor(local_p.y * 3.0)))) * 0.35;
    vec3 paint = mix(vehicle_color, vehicle_color * 1.6 + vec3(0.08, 0.14, 0.24), flake * 0.42);
    ALBEDO = COLOR.rgb * mix(paint, vec3(0.16, 0.14, 0.12), clamp(grime * 0.55 + streak, 0.0, 0.75));
    METALLIC = mix(metallic_amount, 0.15, grime);
    ROUGHNESS = mix(0.14, 0.78, grime);
    SPECULAR = 0.55;
    CLEARCOAT = 1.0 - grime * 0.85;
    CLEARCOAT_ROUGHNESS = mix(0.04, 0.08, grime);
    float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
    float fres = 0.04 + 0.96 * pow(1.0 - ndv, 5.0);
    vec3 rw = reflect(-VIEW, NORMAL);
    vec3 refl_env = mix(sky_hor * 0.35, mix(sky_hor, sky_top, clamp(rw.y, 0.0, 1.0)), smoothstep(-0.1, 0.25, rw.y));
    EMISSION = refl_env * fres * 0.18 * sky_lum * (1.0 - grime);
}
