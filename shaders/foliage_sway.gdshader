shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap;
uniform float wind_strength : hint_range(0.0, 1.5) = 0.20;
void vertex() {
    float sway = sin(TIME * (1.8 + wind_strength * 2.2) + VERTEX.x * 2.5 + INSTANCE_CUSTOM.x * 6.28) * (0.06 + wind_strength * 0.20) * UV.y;
    VERTEX.x += sway; VERTEX.z += sway * 0.6;
}
void fragment() {
    vec4 tex = texture(leaf_tex, UV);
    ALBEDO = tex.rgb * COLOR.rgb; ALPHA = tex.a; ALPHA_SCISSOR_THRESHOLD = 0.45;
    ROUGHNESS = 0.78; BACKLIGHT = vec3(0.28, 0.36, 0.12);
}
