extends Control

var veh_pos := Vector3.ZERO; var veh_yaw: float = 0.0
var fuel_pts: Array = []; var sig_green: bool = true; var lesson_tgt := Vector3.ZERO; var has_tgt: bool = false
var wheel_mode: bool = false; var wheel_angle: float = 0.0; var wheel_rect := Rect2(36, 510, 180, 180)

func _draw() -> void:
    var rc := Vector2(100, 185); var rad: float = 64.0
    draw_circle(rc, rad + 3.0, Color(0.28, 0.62, 0.88, 0.45))
    draw_circle(rc, rad, Color(0.05, 0.07, 0.11, 0.82))
    # Road crosshairs in radar space
    var sc: float = 0.28
    for r_world in [Vector3(0, 0, veh_pos.z), Vector3(veh_pos.x, 0, 0)]:
        var p := _to_radar(r_world, rc, rad, sc)
        draw_circle(p, 2.0, Color(0.3, 0.35, 0.42, 0.5))
    var sig_p := _to_radar(Vector3.ZERO, rc, rad, sc)
    if sig_p.distance_to(rc) < rad - 4.0: draw_circle(sig_p, 4.5, Color(0.15, 0.95, 0.4) if sig_green else Color(0.95, 0.22, 0.2))
    for fp: Vector3 in fuel_pts:
        var p := _to_radar(fp, rc, rad, sc)
        if p.distance_to(rc) < rad - 4.0: draw_circle(p, 4.0, Color(0.2, 0.95, 0.5))
    if has_tgt:
        var tp := _to_radar(lesson_tgt, rc, rad, sc)
        var dir := (tp - rc).limit_length(rad - 6.0)
        draw_circle(rc + dir, 5.5, Color(1.0, 0.82, 0.15))
    draw_circle(rc, 4.5, Color(0.3, 0.85, 1.0))
    draw_line(rc, rc + Vector2(0, -10), Color.WHITE, 2.0)
    if wheel_mode:
        var wc := wheel_rect.get_center(); var wr: float = wheel_rect.size.x * 0.44
        draw_set_transform(wc, wheel_angle, Vector2.ONE)
        for d in [PI * 0.5, 0.0, PI]:
            draw_line(Vector2.ZERO, Vector2.from_angle(d) * wr, Color(0.55, 0.58, 0.63), 20.0, true)
        draw_arc(Vector2.ZERO, wr, 0, TAU, 64, Color(0.07, 0.06, 0.06), 30.0, true)
        draw_arc(Vector2.ZERO, wr + 14.0, 0, TAU, 64, Color(0.45, 0.47, 0.52), 2.0, true)
        draw_arc(Vector2.ZERO, wr - 9.0, 0, TAU, 64, Color(0.75, 0.55, 0.30, 0.7), 1.5, true)
        draw_arc(Vector2.ZERO, wr, -PI * 0.54, -PI * 0.46, 8, Color(0.95, 0.2, 0.15), 30.0, true)
        draw_circle(Vector2.ZERO, 36.0, Color(0.10, 0.11, 0.13))
        draw_arc(Vector2.ZERO, 26.0, 0, TAU, 32, Color(0.75, 0.77, 0.82), 3.0, true)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _to_radar(wp: Vector3, rc: Vector2, _rad: float, sc: float) -> Vector2:
    var d := Vector2(wp.x - veh_pos.x, wp.z - veh_pos.z) * sc
    var c := cos(-veh_yaw); var s := sin(-veh_yaw)
    return rc + Vector2(d.x * c - d.y * s, -(d.x * s + d.y * c))
