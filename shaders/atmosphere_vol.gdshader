shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, blend_mix;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 sun_dir_world = vec3(0.45, 0.62, 0.64);
uniform vec3 ray_col : source_color = vec3(1.0, 0.88, 0.66);
uniform vec3 fog_col : source_color = vec3(0.68, 0.80, 0.90);
uniform float ray_strength : hint_range(0.0, 1.0) = 0.26;
uniform float fog_density : hint_range(0.0, 0.05) = 0.0018;
uniform float enabled : hint_range(0.0, 1.0) = 1.0;

void vertex() {
    POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
    if (enabled < 0.5) {
        discard;
    }
    float raw_depth = texture(depth_tex, SCREEN_UV).x;
    vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw_depth * 2.0 - 1.0);
    vec4 view_pos = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
    float safe_w = abs(view_pos.w) > 0.0001 ? view_pos.w : (view_pos.w >= 0.0 ? 0.0001 : -0.0001);
    view_pos.xyz /= safe_w;
    vec3 world_dir = normalize((INV_VIEW_MATRIX * vec4(normalize(view_pos.xyz), 0.0)).xyz);
    float fog_a = 0.0;
    if (raw_depth < 0.9999) {
        float dist = length(view_pos.xyz);
        fog_a = clamp(1.0 - exp(-dist * fog_density), 0.0, 0.82);
    }
    float sun_align = max(dot(world_dir, normalize(sun_dir_world)), 0.0);
    float shaft_gate = raw_depth >= 0.9999 ? 1.0 : clamp(length(view_pos.xyz) / 90.0, 0.15, 1.0);
    float rays = pow(sun_align, 7.0) * ray_strength * shaft_gate;
    vec3 out_col = mix(ray_col, fog_col, clamp(fog_a / max(fog_a + rays, 0.001), 0.0, 1.0));
    ALBEDO = out_col;
    ALPHA = clamp(fog_a * 0.55 + rays * 0.55, 0.0, 0.85);
}
