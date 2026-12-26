shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float speed_norm : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y);
}

void fragment() {
    vec2 suv = SCREEN_UV;
    vec2 dir = suv - vec2(0.5);
    float dist = length(dir);
    vec3 col = textureLod(screen_tex, suv, 0.0).rgb;
    if (speed_norm > 0.04) {
        float sm = speed_norm * smoothstep(0.28, 0.75, dist) * 0.014;
        col = (col + textureLod(screen_tex, suv - dir * sm, 0.0).rgb + textureLod(screen_tex, suv - dir * sm * 2.0, 0.0).rgb) / 3.0;
    }
    float luma = dot(col, vec3(0.299, 0.587, 0.114));
    vec3 teal_sh = col * vec3(0.92, 0.99, 1.06);
    vec3 warm_hi = col * vec3(1.06, 1.01, 0.93);
    col = mix(teal_sh, warm_hi, smoothstep(0.18, 0.75, luma));
    col *= 1.0 - smoothstep(0.45, 0.95, dist) * 0.18;
    col += (hash21(suv * 640.0 + TIME) - 0.5) * 0.014;
    COLOR = vec4(col, 1.0);
}
