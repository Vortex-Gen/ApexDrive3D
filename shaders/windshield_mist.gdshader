shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

uniform float speed_norm : hint_range(0.0, 1.0) = 0.0;
uniform vec3 sky_tint : source_color = vec3(0.62, 0.78, 0.90);

float hash21(vec2 p) {
    p = fract(p * vec2(234.34, 435.345)); p += dot(p, p + 34.23); return fract(p.x * p.y);
}

void fragment() {
    float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
    float fres = 0.04 + 0.96 * pow(1.0 - ndv, 4.5);
    vec2 suv = UV * vec2(22.0, 3.0) + vec2(0.0, -TIME * (0.4 + speed_norm * 4.5));
    float streak = smoothstep(0.91, 0.99, hash21(floor(suv))) * speed_norm * 0.18;
    float dust = smoothstep(0.975, 1.0, hash21(floor(UV * 120.0))) * 0.09;
    ALBEDO = mix(sky_tint, vec3(0.92, 0.96, 1.0), streak + dust);
    ROUGHNESS = 0.04;
    METALLIC = 0.15;
    ALPHA = clamp(0.09 + fres * 0.24 + streak + dust, 0.0, 0.48);
}
