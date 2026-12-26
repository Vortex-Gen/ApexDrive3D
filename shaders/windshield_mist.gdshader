shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

uniform float speed_norm : hint_range(0.0, 1.0) = 0.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.15;
uniform float wiper_phase : hint_range(-1.0, 1.0) = -1.0;
uniform float wipers_active : hint_range(0.0, 1.0) = 0.0;
uniform vec3 sky_tint : source_color = vec3(0.62, 0.78, 0.90);

float hash21(vec2 p) { p = fract(p * vec2(234.34, 435.345)); p += dot(p, p + 34.23); return fract(p.x * p.y); }
void fragment() {
    float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
    float fres = 0.04 + 0.96 * pow(1.0 - ndv, 4.5);
    vec2 suv = UV * vec2(22.0, 3.0) + vec2(0.0, -TIME * (0.4 + speed_norm * 4.5));
    float streak = smoothstep(0.91, 0.99, hash21(floor(suv))) * max(speed_norm, wetness * 0.85) * 0.22;
    float beads = smoothstep(0.94, 0.99, hash21(floor(UV * 68.0))) * wetness * 0.24;
    float dust = smoothstep(0.975, 1.0, hash21(floor(UV * 120.0))) * 0.08;
    float arc_dist = abs(UV.x - 0.5 - wiper_phase * 0.35);
    float cleared = wipers_active * (1.0 - smoothstep(0.05, 0.28, arc_dist)) * (1.0 - UV.y * 0.4);
    float fx = clamp((streak + beads) * (1.0 - cleared * 0.88) + dust, 0.0, 0.36);
    ALBEDO = mix(sky_tint, vec3(0.92, 0.96, 1.0), fx);
    ROUGHNESS = 0.04; METALLIC = 0.15;
    ALPHA = clamp(0.08 + fres * 0.22 + fx, 0.0, 0.46);
}
