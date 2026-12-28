extends Control
var main; var voice := ""; var line := ""; var t_say := 0.0; var cool := 0.0; var t := 0.0; var last_toast := ""
var wind: AudioStreamPlayer; var rain: AudioStreamPlayer; var birds: AudioStreamPlayer

func setup(m) -> void:
    main = m; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
    for l in ["en", "hi"]:
        var v := DisplayServer.tts_get_voices_for_language(l) if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) else PackedStringArray()
        if not v.is_empty(): voice = v[0]; break
    call_deferred("_init_loops")
    var e: Environment = m.world_env.environment
    e.adjustment_enabled = true; e.adjustment_contrast = 1.08; e.adjustment_saturation = 1.15; e.glow_intensity = 0.45; e.fog_density = 0.0016
    for n in m.find_children("*", "Panel", true, false): _pretty(n)

func _pretty(p: Panel) -> void:
    if p.size.y < 200.0: return
    var s := StyleBoxFlat.new(); s.bg_color = Color(0.04, 0.06, 0.10, 0.96); s.border_color = Color(1.0, 0.72, 0.2)
    s.border_width_top = 6; s.set_corner_radius_all(24); s.shadow_size = 30; s.shadow_color = Color(0, 0, 0, 0.6)
    p.add_theme_stylebox_override("panel", s)
    p.visibility_changed.connect(func():
        if p.visible: p.modulate.a = 0.0; p.create_tween().tween_property(p, "modulate:a", 1.0, 0.25))

func _init_loops() -> void:
    wind = _loop(0); rain = _loop(1); birds = _loop(2)

func _loop(kind: int) -> AudioStreamPlayer:
    var n := 11025; var data := PackedByteArray(); data.resize(n * 2); var low := 0.0
    for i in n:
        var x := float(i) / 11025.0; var s := 0.0
        if kind == 0: low = lerpf(low, randf_range(-1, 1), 0.04); s = low * 2.5
        elif kind == 1: s = randf_range(-1, 1) * (0.25 + (0.6 if randf() > 0.996 else 0.0))
        elif fmod(x, 1.3) < 0.24 and fmod(x, 0.08) < 0.05: s = sin(TAU * (3200.0 * x + 25.0 * sin(x * 40.0))) * 0.25
        data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 30000))
    var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 11025; w.data = data
    w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = n
    var p := AudioStreamPlayer.new(); p.stream = w; p.volume_db = -80.0; add_child(p); p.play(); return p

func say(s: String) -> void:
    line = s; t_say = 4.0; cool = 9.0
    if voice != "": DisplayServer.tts_stop(); DisplayServer.tts_speak(s, voice)

func _process(d: float) -> void:
    t += d; t_say -= d; cool -= d
    var v = main.active_veh; var kmh: float = v.linear_velocity.length() * 3.6; var env: int = main.env_mgr.current_preset
    var foot: bool = main.walker.active
    if wind == null or rain == null or birds == null: return
    wind.volume_db = lerpf(-60.0, -8.0, clampf(kmh / 150.0, 0.0, 1.0))
    rain.volume_db = -14.0 if env == 3 else -80.0
    birds.volume_db = -18.0 if (env < 2 and kmh < 30.0) else -80.0
    if main.toast_lbl.visible and main.toast_lbl.text != last_toast and not main.acad.active_lesson.is_empty():
        last_toast = main.toast_lbl.text; say(last_toast)
    if cool <= 0.0 and not foot:
        if kmh > 100.0: say("Speed bahut zyada hai, thoda dheere chalao.")
        elif env >= 2 and v.light_mode == 0: say("Headlight on karo.")
        elif kmh > 25.0 and absf(v.steering) > 0.2 and not (v.ind_left or v.ind_right): say("Mudne se pehle indicator do.")
        elif main.crash.damage > 45.0: say("Gaadi damage ho gayi. Aaram se chalao.")
    queue_redraw()

func _draw() -> void:
    if t_say <= 0.0 or main.menu_panel.visible: return
    var c := Vector2(size.x * 0.5 - 250, 200)
    draw_rect(Rect2(c.x + 40, c.y - 26, 480, 52), Color(0.04, 0.06, 0.10, 0.88))
    draw_circle(c, 40, Color(1.0, 0.72, 0.2)); draw_circle(c + Vector2(0, 4), 30, Color(0.72, 0.50, 0.36))
    draw_arc(c + Vector2(0, -2), 29, PI, TAU, 24, Color(0.08, 0.05, 0.04), 14.0)
    for x in [-10, 10]: draw_circle(c + Vector2(x, 0), 3.5, Color(0.05, 0.05, 0.06))
    draw_circle(c + Vector2(0, 18), 3.0 + absf(sin(t * 12.0)) * 4.0 * float(t_say > 1.5), Color(0.35, 0.08, 0.08))
    draw_string(ThemeDB.fallback_font, c + Vector2(52, 7), line, HORIZONTAL_ALIGNMENT_LEFT, 460, 17, Color.WHITE)
