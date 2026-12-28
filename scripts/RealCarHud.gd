extends Control
var gas_rect := Rect2(); var brk_rect := Rect2(); var hb_rect := Rect2(); var left_rect := Rect2(); var right_rect := Rect2()
var eng_rect := Rect2(); var nos_rect := Rect2(); var walk_rect := Rect2(); var icon_rects := {}; var sel_rects := {}
var held_map := {"gas": false, "brk": false, "hb": false, "left": false, "right": false, "horn": false, "nos": false}
var ind_l := false; var ind_r := false; var hazard := false; var wipers := false; var engine_on := true; var on_foot := false
var show_sel := true; var selector := "D"; var gear_str := "1"; var light_mode := 0; var steer_mode := 0
var kmh := 0.0; var rpm := 900.0; var max_rpm := 7200.0; var fuel := 100.0; var nos_fuel := 100.0; var gas_amt := 0.0; var brk_amt := 0.0
var dial_pos := Vector2(); var _t := 0.0; var _k := 0.0; var _r := 0.0; var coins: int = 0; var biome_str: String = "ACADEMY HUB"

func setup_layout(vp: Vector2) -> void:
    set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
    left_rect = Rect2(36, vp.y - 148, 112, 112); right_rect = Rect2(162, vp.y - 148, 112, 112)
    gas_rect = Rect2(vp.x - 130, vp.y - 220, 96, 196); brk_rect = Rect2(vp.x - 276, vp.y - 150, 128, 120)
    hb_rect = Rect2(vp.x - 384, vp.y - 128, 90, 90); eng_rect = Rect2(vp.x - 376, vp.y - 232, 80, 80)
    nos_rect = Rect2(vp.x - 260, vp.y - 236, 76, 76); dial_pos = Vector2(vp.x * 0.5 - 20, vp.y - 92)
    icon_rects = {"ind_l": Rect2(20, 14, 68, 54), "ind_r": Rect2(96, 14, 68, 54), "lights": Rect2(180, 18, 52, 46), "hazard": Rect2(240, 14, 58, 54), "wiper": Rect2(306, 18, 52, 46), "horn": Rect2(366, 18, 52, 46)}
    walk_rect = Rect2(430, 18, 52, 46)
    for i in 4: sel_rects["PRND"[i]] = Rect2(vp.x - 240 + i * 56, 122, 52, 46)

func _process(d: float) -> void:
    _t += d * 4.5; _k = lerpf(_k, kmh, minf(1.0, d * 10.0)); _r = lerpf(_r, rpm if engine_on else 0.0, minf(1.0, d * 9.0)); queue_redraw()

func iconize(b: Button) -> void:
    for n in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color"]: b.add_theme_color_override(n, Color.TRANSPARENT)
    b.draw.connect(func(): _icon(b, b.text, b.size * 0.5, Color(0.92, 0.95, 1.0)))

func _icon(ci: CanvasItem, k: String, c: Vector2, col: Color) -> void:
    var line := func(p: Array): ci.draw_polyline(PackedVector2Array(p.map(func(v): return c + v)), col, 3.0, true)
    match k:
        "MENU":
            for y in [-8, 0, 8]: line.call([Vector2(-13, y), Vector2(13, y)])
        "CHASE": line.call([Vector2(-15, -8), Vector2(5, -8), Vector2(5, 8), Vector2(-15, 8), Vector2(-15, -8)]); line.call([Vector2(5, -3), Vector2(15, -9), Vector2(15, 9), Vector2(5, 3)])
        "HOOD": line.call([Vector2(-15, 7), Vector2(-9, -6), Vector2(9, -6), Vector2(15, 7)]); line.call([Vector2(-8, 3), Vector2(0, -3), Vector2(8, 3)])
        "COCKPIT": ci.draw_arc(c + Vector2(0, 2), 13, 0, TAU, 24, col, 2.5); ci.draw_circle(c + Vector2(0, 2), 3, col); line.call([Vector2(-12, 2), Vector2(12, 2)]); line.call([Vector2(0, 2), Vector2(0, 14)])
        "CAR": line.call([Vector2(-17, 5), Vector2(-15, -2), Vector2(-8, -3), Vector2(-4, -10), Vector2(8, -10), Vector2(13, -2), Vector2(17, 0), Vector2(17, 5), Vector2(-17, 5)]); ci.draw_circle(c + Vector2(-9, 7), 4, col); ci.draw_circle(c + Vector2(9, 7), 4, col)
        "BIKE": ci.draw_circle(c + Vector2(-11, 7), 5, col); ci.draw_circle(c + Vector2(11, 7), 5, col); line.call([Vector2(-11, 7), Vector2(-2, -4), Vector2(7, -4), Vector2(11, 7)]); line.call([Vector2(5, -10), Vector2(9, -10), Vector2(7, -4)])
        "STORE": line.call([Vector2(-11, -5), Vector2(11, -5), Vector2(13, 12), Vector2(-13, 12), Vector2(-11, -5)]); ci.draw_arc(c + Vector2(0, -5), 6, PI, TAU, 10, col, 3.0)
        "ACADEMY": line.call([Vector2(-17, -3), Vector2(0, -11), Vector2(17, -3), Vector2(0, 5), Vector2(-17, -3)]); line.call([Vector2(-9, 2), Vector2(-9, 10), Vector2(9, 10), Vector2(9, 2)])
        "G+": line.call([Vector2(-11, 5), Vector2(0, -7), Vector2(11, 5)])
        "G-": line.call([Vector2(-11, -5), Vector2(0, 7), Vector2(11, -5)])
        "ind_l": ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, 0), c + Vector2(0, -15), c + Vector2(0, -6), c + Vector2(17, -6), c + Vector2(17, 6), c + Vector2(0, 6), c + Vector2(0, 15)]), col)
        "ind_r": ci.draw_colored_polygon(PackedVector2Array([c + Vector2(20, 0), c + Vector2(0, -15), c + Vector2(0, -6), c + Vector2(-17, -6), c + Vector2(-17, 6), c + Vector2(0, 6), c + Vector2(0, 15)]), col)
        "lights":
            ci.draw_arc(c + Vector2(2, 0), 10, -PI * 0.5, PI * 0.5, 12, col, 3.0); line.call([Vector2(2, -10), Vector2(2, 10)])
            for y in [-7, 0, 7]: line.call([Vector2(-15, y + (3 if light_mode == 1 else 0)), Vector2(-4, y)])
        "hazard": line.call([Vector2(0, -16), Vector2(17, 13), Vector2(-17, 13), Vector2(0, -16)]); line.call([Vector2(0, -6), Vector2(9, 8), Vector2(-9, 8), Vector2(0, -6)])
        "wiper": ci.draw_arc(c + Vector2(0, 9), 19, PI * 1.15, PI * 1.85, 12, col, 3.0); line.call([Vector2(0, 10), Vector2(8 * sin(_t) if wipers else 7.0, -9)])
        "horn": line.call([Vector2(-14, -4), Vector2(-4, -4), Vector2(11, -12), Vector2(11, 12), Vector2(-4, 4), Vector2(-14, 4), Vector2(-14, -4)])
        "walk": ci.draw_circle(c + Vector2(1, -12), 4, col); line.call([Vector2(1, -7), Vector2(0, 3), Vector2(-6, 14)]); line.call([Vector2(0, 3), Vector2(7, 13)]); line.call([Vector2(-8, 1), Vector2(1, -5), Vector2(8, 0)])
        "power": ci.draw_arc(c, 17, -PI * 0.3, PI * 1.3, 24, col, 4.0); line.call([Vector2(0, -22), Vector2(0, -4)])
        "nos": line.call([Vector2(0, -20), Vector2(11, 0), Vector2(8, 13), Vector2(-8, 13), Vector2(-11, 0), Vector2(-4, -6), Vector2(0, -20)])

func _round(r: Rect2, on: bool, col: Color) -> Vector2:
    var c := r.get_center(); var rad := r.size.x * 0.5
    draw_circle(c, rad, Color(0.62, 0.65, 0.70)); draw_circle(c, rad - 4, col.darkened(0.55) if on else Color(0.07, 0.08, 0.10))
    draw_arc(c, rad - 7, 0, TAU, 32, col if on else col.darkened(0.45), 2.0, true); return c

func _pedal(r: Rect2, amt: float) -> void:
    var p := r.grow(-amt * 8.0)
    draw_rect(p.grow(5), Color(0.04, 0.04, 0.05, 0.9)); draw_rect(p, Color(0.55, 0.58, 0.62).darkened(amt * 0.35))
    var y := p.position.y + 14
    while y < p.end.y - 10:
        draw_rect(Rect2(p.position.x + 12, y, p.size.x - 24, 8), Color(0.10, 0.11, 0.13)); y += 22

func _gauge(c: Vector2, rad: float, frac: float, ticks: int, red: float, txt: String) -> void:
    draw_circle(c, rad + 5, Color(0.6, 0.63, 0.68)); draw_circle(c, rad, Color(0.03, 0.04, 0.06, 0.95))
    for i in ticks + 1:
        var f := float(i) / ticks; var d := Vector2.from_angle(PI * (0.75 + 1.5 * f))
        draw_line(c + d * (rad - 4), c + d * (rad - 14), Color(1, 0.2, 0.15) if f >= red else Color.WHITE, 2.0, true)
    var n := Vector2.from_angle(PI * (0.75 + 1.5 * clampf(frac, 0.0, 1.0)))
    draw_line(c - n * 10, c + n * (rad - 12), Color(1.0, 0.3, 0.1), 3.5, true); draw_circle(c, 7, Color(0.75, 0.77, 0.80))
    draw_string(ThemeDB.fallback_font, c + Vector2(-rad, rad * 0.62), txt, HORIZONTAL_ALIGNMENT_CENTER, rad * 2, int(rad * 0.28), Color.WHITE)

func _draw() -> void:
    var on := int(_t) % 2 == 0
    _icon(self, "walk", _round(walk_rect, on_foot, Color(1, 0.8, 0.2)), Color.WHITE)
    draw_rect(Rect2(20, 74, 290, 30), Color(0.05, 0.07, 0.11, 0.82), true)
    draw_rect(Rect2(20, 74, 290, 30), Color(0.32, 0.72, 0.96, 0.55), false, 1.5)
    draw_string(ThemeDB.fallback_font, Vector2(32, 95), "%d C  |  %s" % [coins, biome_str], HORIZONTAL_ALIGNMENT_LEFT, 268, 15, Color(0.95, 0.97, 1.0))
    if steer_mode == 0 or on_foot:
        _icon(self, "ind_l", _round(left_rect, held_map["left"], Color(0.3, 0.8, 1)), Color.WHITE)
        _icon(self, "ind_r", _round(right_rect, held_map["right"], Color(0.3, 0.8, 1)), Color.WHITE)
    if on_foot:
        _pedal(gas_rect, 1.0 if held_map["gas"] else 0.0); _icon(self, "walk", _round(hb_rect, held_map["hb"], Color(0.2, 0.9, 0.5)), Color.WHITE); return
    var st := {"ind_l": [(ind_l or hazard) and on, Color(0.2, 0.95, 0.4)], "ind_r": [(ind_r or hazard) and on, Color(0.2, 0.95, 0.4)], "lights": [light_mode > 0, Color(0.3, 0.7, 1) if light_mode == 2 else Color(0.2, 0.95, 0.5)], "hazard": [hazard and on, Color(1, 0.2, 0.15)], "wiper": [wipers, Color(0.35, 0.85, 1)], "horn": [held_map["horn"], Color(1, 0.8, 0.2)]}
    for k in icon_rects:
        var lit: bool = st[k][0]; _icon(self, k, _round(icon_rects[k], lit, st[k][1]), st[k][1] if lit else Color(0.8, 0.84, 0.9))
    _pedal(gas_rect, gas_amt); _pedal(brk_rect, brk_amt)
    var c := _round(hb_rect, held_map["hb"], Color(1, 0.2, 0.2)); draw_arc(c, 24, 0, TAU, 24, Color.WHITE, 3.0)
    draw_string(ThemeDB.fallback_font, c + Vector2(-20, 10), "P", HORIZONTAL_ALIGNMENT_CENTER, 40, 28, Color.WHITE)
    var ec := Color(0.2, 0.95, 0.45) if engine_on else Color(1, 0.5, 0.15)
    _icon(self, "power", _round(eng_rect, engine_on, ec), ec)
    c = _round(nos_rect, held_map["nos"], Color(0.25, 0.75, 1)); _icon(self, "nos", c, Color.WHITE)
    draw_arc(c, 42, -PI * 0.5, -PI * 0.5 + TAU * nos_fuel / 100.0, 32, Color(0.25, 0.8, 1), 5.0, true)
    _gauge(dial_pos, 84, _k / 240.0, 12, 0.85, "%d" % int(_k))
    _gauge(dial_pos + Vector2(150, 22), 58, _r / max_rpm, 8, 0.8, gear_str)
    _gauge(dial_pos + Vector2(-140, 40), 40, fuel / 100.0, 4, 2.0, "F")
    if show_sel:
        for k in sel_rects:
            var r: Rect2 = sel_rects[k]; var sel: bool = selector == k
            draw_rect(r, Color(1, 0.75, 0.15) if sel else Color(0.06, 0.07, 0.10, 0.85)); draw_rect(r, Color(0.6, 0.63, 0.68), false, 2.0)
            draw_string(ThemeDB.fallback_font, Vector2(r.position.x, r.end.y - 13), k, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Color.BLACK if sel else Color.WHITE)
