shader_type sky;

uniform vec3 zenith_col : source_color = vec3(0.14, 0.38, 0.78);
uniform vec3 horizon_col : source_color = vec3(0.68, 0.80, 0.90);
uniform vec3 ground_col : source_color = vec3(0.22, 0.24, 0.23);
uniform vec3 sun_tint : source_color = vec3(1.0, 0.94, 0.82);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.45;
uniform float cloud_darkness : hint_range(0.0, 1.0) = 0.15;
uniform float star_intensity : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}
float vnoise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
    float v = 0.0; float a = 0.5;
    for (int i = 0; i < 3; i++) { v += a * vnoise(p); p = p * 2.07 + vec2(13.1, 7.7); a *= 0.5; }
    return v;
}
void sky() {
    vec3 dir = normalize(EYEDIR);
    float up = clamp(dir.y, 0.0, 1.0);
    vec3 col = mix(horizon_col, zenith_col, pow(up, 0.52));
    if (dir.y < 0.0) col = mix(horizon_col, ground_col, clamp(-dir.y * 4.0, 0.0, 1.0));
    vec3 sun_dir = LIGHT0_ENABLED ? normalize(LIGHT0_DIRECTION) : normalize(vec3(0.45, 0.62, 0.64));
    float cos_t = max(dot(dir, sun_dir), 0.0);
    float mie = (pow(cos_t, 5.0) * 0.28 + pow(cos_t, 42.0) * 0.72) * (1.0 - cloud_darkness * 0.62);
    float disc = smoothstep(0.9987, 0.9995, cos_t) * 2.8 * (1.0 - cloud_darkness * 0.85);
    col += sun_tint * (mie + disc);
    if (dir.y > 0.05 && star_intensity > 0.05) {
        vec2 suv = floor(dir.xz / (dir.y + 0.35) * 190.0);
        float sh = hash21(suv);
        float twinkle = 0.72 + 0.28 * sin(TIME * 2.4 + sh * 40.0);
        float star = smoothstep(0.9955, 0.9995, sh) * twinkle * smoothstep(0.05, 0.32, dir.y);
        col += vec3(0.86, 0.92, 1.0) * star * star_intensity * 1.5;
        vec3 moon_dir = normalize(vec3(-0.35, 0.48, 0.80));
        float mcos = max(dot(dir, moon_dir), 0.0);
        col += vec3(0.76, 0.86, 1.0) * (smoothstep(0.9985, 0.9992, mcos) * 1.8 + pow(mcos, 28.0) * 0.26) * star_intensity;
    }
    if (dir.y > 0.02 && cloud_cover > 0.01) {
        vec2 cuv = dir.xz / (dir.y + 0.18) * 1.15 + vec2(TIME * 0.010, TIME * 0.004);
        float c1 = fbm(cuv); float c2 = fbm(cuv * 2.1 - vec2(TIME * 0.014, 0.0));
        float thr = mix(0.72, 0.22, cloud_cover);
        float cld = smoothstep(thr, thr + 0.26, c1 * 0.7 + c2 * 0.35) * smoothstep(0.02, 0.20, dir.y);
        vec3 c_base = mix(vec3(0.88, 0.91, 0.96), vec3(0.16, 0.20, 0.28), cloud_darkness);
        vec3 c_lit = mix(c_base, sun_tint * 1.35, pow(cos_t, 3.5) * 0.72 + (1.0 - c2) * 0.22);
        col = mix(col, c_lit, cld * 0.86);
    }
    COLOR = col;
}
