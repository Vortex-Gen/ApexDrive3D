shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 wall_col : source_color = vec3(0.66, 0.64, 0.60);
uniform vec3 frame_col : source_color = vec3(0.22, 0.24, 0.28);
uniform vec3 sky_refl : source_color = vec3(0.56, 0.72, 0.88);
varying vec3 world_p;
varying vec3 world_n;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

void vertex() {
    world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
    vec2 tp = abs(world_n.y) > 0.7 ? world_p.xz : (abs(world_n.x) > 0.7 ? world_p.zy : world_p.xy);
    vec2 cell = floor(tp * vec2(0.32, 0.28));
    vec2 f = fract(tp * vec2(0.32, 0.28));
    float seed = hash21(cell);
    bool is_win = (abs(world_n.y) < 0.7) && f.x > 0.14 && f.x < 0.86 && f.y > 0.18 && f.y < 0.86;
    if (is_win) {
        vec3 vdir = normalize(world_p - CAMERA_POSITION_WORLD);
        vec2 par = f + vdir.xy * 0.24;
        float room_shade = smoothstep(0.0, 1.0, par.y) * 0.45 + 0.12;
        float lit = step(0.76, seed);
        vec3 interior = mix(vec3(0.06, 0.09, 0.13) * room_shade, vec3(0.85, 0.72, 0.45), lit * 0.45);
        float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
        float fres = pow(1.0 - ndv, 4.0);
        ALBEDO = mix(interior, sky_refl, fres * 0.72);
        ROUGHNESS = 0.08 + seed * 0.08;
        METALLIC = 0.35;
        EMISSION = vec3(0.85, 0.70, 0.40) * lit * 0.22;
    } else {
        float tint = 0.86 + seed * 0.24;
        float brick = step(0.08, fract(tp.y * 4.0)) * step(0.04, fract(tp.x * 2.0 + step(0.5, fract(tp.y * 2.0)) * 0.5));
        float dirt = 0.75 + 0.25 * smoothstep(0.0, 9.0, world_p.y);
        ALBEDO = mix(wall_col * tint, frame_col, (f.x < 0.14 || f.x > 0.86) ? 0.35 : 0.0) * (0.82 + 0.18 * brick) * dirt;
        if (f.y < 0.07) ALBEDO = wall_col * 1.25;
        ROUGHNESS = 0.78 + seed * 0.15;
        METALLIC = 0.04;
    }
    if (abs(world_n.y) < 0.7 && world_p.y < 3.6) {
        float bay = floor(tp.x * 0.22); float fx = fract(tp.x * 0.22);
        vec3 awn = 0.25 + 0.55 * vec3(hash21(vec2(bay, 1.0)), hash21(vec2(bay, 2.0)), hash21(vec2(bay, 3.0)));
        bool glass = fx > 0.08 && fx < 0.92 && world_p.y < 2.6;
        ALBEDO = glass ? vec3(0.05, 0.08, 0.11) : wall_col * 0.5;
        ROUGHNESS = glass ? 0.06 : 0.8; METALLIC = glass ? 0.5 : 0.0;
        EMISSION = glass ? vec3(0.9, 0.72, 0.45) * 0.12 * step(world_p.y, 1.9) : vec3(0.0);
        if (world_p.y > 2.6 && world_p.y < 3.3) ALBEDO = awn * (0.8 + 0.2 * step(0.5, fract(tp.x * 2.0)));
    }
}
