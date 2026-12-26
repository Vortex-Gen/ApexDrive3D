shader_type sky;

uniform vec3 zenith_col : source_color = vec3(0.14, 0.38, 0.78);
uniform vec3 horizon_col : source_color = vec3(0.68, 0.80, 0.90);
uniform vec3 ground_col : source_color = vec3(0.22, 0.24, 0.23);
uniform vec3 sun_tint : source_color = vec3(1.0, 0.94, 0.82);

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float vnoise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i); float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0)); float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
    float v = 0.0; float a = 0.5;
    for (int i = 0; i < 3; i++) {
        v += a * vnoise(p);
        p = p * 2.07 + vec2(13.1, 7.7);
        a *= 0.5;
    }
    return v;
}

void sky() {
    vec3 dir = normalize(EYEDIR);
    float up = clamp(dir.y, 0.0, 1.0);
    vec3 base_sky = mix(horizon_col, zenith_col, pow(up, 0.55));
    if (dir.y < 0.0) {
        base_sky = mix(horizon_col, ground_col, clamp(-dir.y * 4.0, 0.0, 1.0));
    }
    vec3 sun_dir = LIGHT0_ENABLED ? normalize(LIGHT0_DIRECTION) : normalize(vec3(0.45, 0.62, 0.64));
    float cos_t = max(dot(dir, sun_dir), 0.0);
    float mie = pow(cos_t, 8.0) * 0.35 + pow(cos_t, 64.0) * 0.75;
    float disc = smoothstep(0.9988, 0.9995, cos_t) * 3.2;
    vec3 col = base_sky + sun_tint * (mie + disc);
    if (dir.y > 0.02) {
        vec2 cuv = dir.xz / (dir.y + 0.18) * 1.15 + vec2(TIME * 0.008, TIME * 0.003);
        float c1 = fbm(cuv);
        float c2 = fbm(cuv * 2.1 - vec2(TIME * 0.012, 0.0));
        float cld = smoothstep(0.46, 0.78, c1 * 0.7 + c2 * 0.35) * smoothstep(0.02, 0.22, dir.y);
        vec3 cld_col = mix(vec3(0.84, 0.88, 0.93), sun_tint * 1.25, pow(cos_t, 4.0) * 0.65 + (1.0 - c2) * 0.25);
        col = mix(col, cld_col, cld * 0.78);
    }
    COLOR = col;
}
