shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float speed_norm : hint_range(0.0, 1.0) = 0.0;
uniform float bloom_strength : hint_range(0.0, 1.0) = 0.28;
uniform float blur_enable : hint_range(0.0, 1.0) = 1.0;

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
    if (blur_enable > 0.5 && speed_norm > 0.06) {
        float sm = speed_norm * smoothstep(0.26, 0.78, dist) * 0.016;
        col = (col + textureLod(screen_tex, suv - dir * sm, 0.0).rgb + textureLod(screen_tex, suv - dir * sm * 2.0, 0.0).rgb) / 3.0;
    }
    if (bloom_strength > 0.01) {
        vec2 px = SCREEN_PIXEL_SIZE * 2.8;
        vec3 b = (textureLod(screen_tex, suv + vec2(px.x, 0.0), 0.0).rgb + textureLod(screen_tex, suv - vec2(px.x, 0.0), 0.0).rgb + textureLod(screen_tex, suv + vec2(0.0, px.y), 0.0).rgb + textureLod(screen_tex, suv - vec2(0.0, px.y), 0.0).rgb) * 0.25;
        float bl = max(dot(b, vec3(0.299, 0.587, 0.114)) - 0.78, 0.0);
        col += b * bl * bloom_strength;
    }
    float luma = dot(col, vec3(0.299, 0.587, 0.114));
    vec3 teal_sh = col * vec3(0.92, 0.99, 1.06);
    vec3 warm_hi = col * vec3(1.06, 1.01, 0.93);
    col = mix(teal_sh, warm_hi, smoothstep(0.18, 0.75, luma));
    col *= 1.0 - smoothstep(0.45, 0.95, dist) * 0.16;
    col += (hash21(suv * 640.0 + TIME) - 0.5) * 0.012;
    COLOR = vec4(col, 1.0);
}
