extends Control

var gas_rect := Rect2(); var brk_rect := Rect2(); var hb_rect := Rect2()
var left_rect := Rect2(); var right_rect := Rect2(); var icon_rects := {}
var eng_rect := Rect2(); var nos_rect := Rect2(); var walk_rect := Rect2()
var held_map := {"gas": false, "brk": false, "hb": false, "left": false, "right": false, "horn": false, "nos": false}
var ind_l: bool = false; var ind_r: bool = false; var hazard: bool = false; var wipers: bool = false
var engine_on: bool = true; var nos_fuel: float = 100.0; var on_foot: bool = false
var light_mode: int = 0; var steer_mode: int = 0; var _blink_t: float = 0.0
var kmh: float = 0.0; var rpm: float = 900.0; var max_rpm: float = 7200.0; var gear_str: String = "1"
var dial_pos := Vector2()

func setup_layout(vp: Vector2) -> void:
    set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
    left_rect = Rect2(36, vp.y - 148, 112, 112); right_rect = Rect2(162, vp.y - 148, 112, 112)
    gas_rect = Rect2(vp.x - 142, vp.y - 216, 108, 184); brk_rect = Rect2(vp.x - 278, vp.y - 150, 118, 116)
    hb_rect = Rect2(vp.x - 386, vp.y - 132, 90, 90); dial_pos = Vector2(vp.x - 86, vp.y - 295)
    eng_rect = Rect2(vp.x - 380, vp.y - 235, 76, 76); nos_rect = Rect2(vp.x - 278, vp.y - 235, 116, 56)
    walk_rect = Rect2(386, 76, 70, 42)
    icon_rects = {"ind_l": Rect2(26, 76, 54, 42), "ind_r": Rect2(86, 76, 54, 42), "lights": Rect2(146, 76, 54, 42), "hazard": Rect2(206, 76, 54, 42), "wiper": Rect2(266, 76, 54, 42), "horn": Rect2(326, 76, 54, 42)}

func _process(delta: float) -> void: _blink_t += delta * 4.5; queue_redraw()

func _draw() -> void:
    var fnt: Font = ThemeDB.fallback_font; var blink_on: bool = (int(_blink_t) % 2 == 0)
    _draw_icon_pill(walk_rect, on_foot, Color(1.0, 0.78, 0.2), "WLK", fnt)
    if steer_mode == 0 or on_foot:
        _draw_round_ctrl(left_rect, held_map["left"], Color(0.32, 0.82, 1.0), "<", fnt)
        _draw_round_ctrl(right_rect, held_map["right"], Color(0.32, 0.82, 1.0), ">", fnt)
    if on_foot:
        _draw_pedal(gas_rect, held_map["gas"], true, fnt, "WALK")
        _draw_round_ctrl(hb_rect, held_map["hb"], Color(0.25, 0.95, 0.55), "RUN", fnt); return
    _draw_tachometer(dial_pos, fnt); _draw_pedal(gas_rect, held_map["gas"], true, fnt, "GAS"); _draw_pedal(brk_rect, held_map["brk"], false, fnt, "BRAKE")
    _draw_round_ctrl(hb_rect, held_map["hb"], Color(0.95, 0.22, 0.22), "(P)", fnt)
    _draw_round_ctrl(eng_rect, engine_on, Color(0.2, 0.95, 0.45) if engine_on else Color(0.95, 0.55, 0.15), "ENG", fnt)
    _draw_nos(nos_rect, held_map["nos"], fnt)
    _draw_icon_pill(icon_rects["ind_l"], (ind_l or hazard) and blink_on, Color(0.2, 0.95, 0.4), "L", fnt)
    _draw_icon_pill(icon_rects["ind_r"], (ind_r or hazard) and blink_on, Color(0.2, 0.95, 0.4), "R", fnt)
    var lc: Color = Color(0.55, 0.65, 0.78) if light_mode == 0 else (Color(0.2, 0.95, 0.5) if light_mode == 1 else Color(0.25, 0.65, 1.0))
    _draw_icon_pill(icon_rects["lights"], light_mode > 0, lc, "LGT", fnt)
    _draw_icon_pill(icon_rects["hazard"], hazard and blink_on, Color(1.0, 0.25, 0.2), "HAZ", fnt)
    _draw_icon_pill(icon_rects["wiper"], wipers, Color(0.35, 0.85, 1.0), "WPR", fnt)
    _draw_icon_pill(icon_rects["horn"], held_map["horn"], Color(1.0, 0.82, 0.22), "HRN", fnt)

func _draw_nos(r: Rect2, held: bool, fnt: Font) -> void:
    draw_rect(r, Color(0.08, 0.22, 0.42, 0.90) if held else Color(0.05, 0.08, 0.13, 0.82), true)
    draw_rect(Rect2(r.position.x + 4, r.end.y - 10, (r.size.x - 8) * clampf(nos_fuel / 100.0, 0.0, 1.0), 6), Color(0.25, 0.78, 1.0), true)
    draw_rect(r, Color(0.35, 0.85, 1.0) if held else Color(0.32, 0.58, 0.85, 0.6), false, 2.0)
    draw_string(fnt, Vector2(r.position.x, r.get_center().y + 2), "NOS %d%%" % int(nos_fuel), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color.WHITE)

func _draw_tachometer(c: Vector2, fnt: Font) -> void:
    var r: float = 52.0; draw_circle(c, r, Color(0.05, 0.07, 0.11, 0.82))
    draw_arc(c, r - 4.0, deg_to_rad(135), deg_to_rad(405), 24, Color(0.18, 0.24, 0.34), 6.0)
    var rn: float = clampf((rpm - 850.0) / maxf(1000.0, max_rpm - 850.0), 0.0, 1.0)
    draw_arc(c, r - 4.0, deg_to_rad(135), deg_to_rad(lerpf(135.0, 405.0, rn)), 20, Color(1.0, 0.22, 0.18) if rn > 0.82 else Color(0.25, 0.85, 1.0), 6.0)
    draw_string(fnt, Vector2(c.x - 36, c.y + 4), "%d" % int(kmh), HORIZONTAL_ALIGNMENT_CENTER, 72, 22, Color.WHITE)
    draw_string(fnt, Vector2(c.x - 36, c.y + 20), "KM/H", HORIZONTAL_ALIGNMENT_CENTER, 72, 10, Color(0.6, 0.78, 0.92))
    draw_string(fnt, Vector2(c.x - 20, c.y + 40), gear_str, HORIZONTAL_ALIGNMENT_CENTER, 40, 16, Color(1.0, 0.85, 0.22))

func _draw_pedal(r: Rect2, pressed: bool, is_gas: bool, fnt: Font, lbl: String) -> void:
    var pr: Rect2 = Rect2(r.position + Vector2(0, 7 if pressed else 0), r.size - Vector2(0, 7 if pressed else 0))
    draw_rect(pr, Color(0.14, 0.30, 0.38, 0.90) if (pressed and is_gas) else (Color(0.38, 0.14, 0.16, 0.90) if pressed else Color(0.08, 0.10, 0.14, 0.84)), true)
    draw_rect(pr, Color(0.35, 0.85, 1.0, 0.90) if (pressed and is_gas) else (Color(1.0, 0.35, 0.35, 0.90) if pressed else Color(0.55, 0.62, 0.72, 0.70)), false, 2.5)
    draw_string(fnt, Vector2(pr.position.x, pr.end.y - 12), lbl, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 14, Color(0.92, 0.96, 1.0))

func _draw_round_ctrl(r: Rect2, pressed: bool, rim: Color, txt: String, fnt: Font) -> void:
    var c: Vector2 = r.get_center(); var rad: float = r.size.x * 0.46
    draw_circle(c, rad, Color(rim.r * 0.35, rim.g * 0.35, rim.b * 0.35, 0.88) if pressed else Color(0.06, 0.08, 0.12, 0.78))
    draw_arc(c, rad, 0, TAU, 28, rim if pressed else Color(rim.r, rim.g, rim.b, 0.55), 3.0)
    draw_string(fnt, Vector2(r.position.x, c.y + 8), txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color.WHITE)

func _draw_icon_pill(r: Rect2, active: bool, col: Color, kind: String, fnt: Font) -> void:
    draw_rect(r, Color(col.r * 0.25, col.g * 0.25, col.b * 0.25, 0.88) if active else Color(0.05, 0.07, 0.11, 0.76), true)
    draw_rect(r, col if active else Color(0.32, 0.45, 0.62, 0.48), false, 2.0)
    var c: Vector2 = r.get_center(); var ic: Color = col if active else Color(0.75, 0.82, 0.90)
    if kind == "L": draw_colored_polygon([c + Vector2(-12, 0), c + Vector2(6, -10), c + Vector2(6, 10)], ic)
    elif kind == "R": draw_colored_polygon([c + Vector2(12, 0), c + Vector2(-6, -10), c + Vector2(-6, 10)], ic)
    elif kind == "WLK": draw_string(fnt, Vector2(r.position.x, c.y + 6), "EXIT" if not on_foot else "DRIVE", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, ic)
    elif kind == "LGT":
        draw_arc(c + Vector2(2, 0), 9.0, -PI * 0.5, PI * 0.5, 12, ic, 3.0)
        for dy in [-6, 0, 6]: draw_line(c + Vector2(-14, dy), c + Vector2(-4, dy + (2 if light_mode == 1 else 0)), ic, 2.0)
    elif kind == "HAZ": draw_polyline([c + Vector2(0, -11), c + Vector2(12, 9), c + Vector2(-12, 9), c + Vector2(0, -11)], ic, 2.5)
    elif kind == "WPR": draw_arc(c + Vector2(0, 6), 14.0, PI * 1.15, PI * 1.85, 12, ic, 2.0); draw_line(c + Vector2(0, 8), c + Vector2(8, -8), ic, 2.5)
    else: draw_string(fnt, Vector2(r.position.x, c.y + 6), "HORN", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, ic)
