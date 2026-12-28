shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float speed_norm : hint_range(0.0, 1.0) = 0.0;
uniform float bloom_strength : hint_range(0.0, 1.0) = 0.0;
uniform float blur_enable : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}
void fragment() {
    vec2 suv = SCREEN_UV;
    vec2 dir = suv - vec2(0.5);
    float dist = length(dir);
    vec3 col = textureLod(screen_tex, suv, 0.0).rgb;
    if (blur_enable > 0.5 && speed_norm > 0.25) {
        float sm = (speed_norm - 0.20) * smoothstep(0.28, 0.80, dist) * 0.015;
        col = (col + textureLod(screen_tex, suv - dir * sm, 0.0).rgb + textureLod(screen_tex, suv - dir * sm * 2.0, 0.0).rgb) * 0.3333;
    }
    if (bloom_strength > 0.01) {
        vec2 px = SCREEN_PIXEL_SIZE * 2.8;
        vec3 b = (textureLod(screen_tex, suv + vec2(px.x, 0.0), 0.0).rgb + textureLod(screen_tex, suv - vec2(px.x, 0.0), 0.0).rgb + textureLod(screen_tex, suv + vec2(0.0, px.y), 0.0).rgb + textureLod(screen_tex, suv - vec2(0.0, px.y), 0.0).rgb) * 0.25;
        float bl = max(dot(b, vec3(0.299, 0.587, 0.114)) - 0.78, 0.0);
        col += b * bl * bloom_strength;
        col += (hash21(suv * 640.0 + TIME) - 0.5) * 0.008;
    }
    float luma = dot(col, vec3(0.299, 0.587, 0.114));
    col = mix(col * vec3(0.91, 0.99, 1.07), col * vec3(1.07, 1.01, 0.92), smoothstep(0.16, 0.74, luma));
    col *= 1.0 - smoothstep(0.44, 0.95, dist) * 0.20;
    COLOR = vec4(col, 1.0);
}
