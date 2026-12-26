extends CanvasLayer

signal language_picked(code: String)
signal lesson_picked(idx: int)
signal free_roam_picked
signal reward_retry_req
signal reward_double_req(coins: int)

const AcademyClass = preload("res://scripts/AcademyManager.gd")
var loc; var lang_panel: Panel; var lessons_panel: Panel; var result_panel: Panel; var result_lbl: Label
var rw_btn: Button; var _last_passed: bool = false; var _last_rw: int = 0

func setup(loc_mgr) -> void:
    loc = loc_mgr; layer = 5
    _build_lang_modal(); _build_lessons_modal(); _build_result_modal()
    if not loc.lang_chosen: lang_panel.visible = true

func _panel_style() -> StyleBoxFlat:
    var s := StyleBoxFlat.new(); s.bg_color = Color(0.05, 0.08, 0.13, 0.92); s.border_color = Color(0.30, 0.68, 0.95, 0.75)
    s.set_border_width_all(2); s.set_corner_radius_all(16); return s
func _btn_style() -> StyleBoxFlat:
    var s := StyleBoxFlat.new(); s.bg_color = Color(0.10, 0.18, 0.30, 0.95); s.border_color = Color(0.35, 0.75, 1.0, 0.65)
    s.set_border_width_all(2); s.set_corner_radius_all(10); return s

func _build_lang_modal() -> void:
    lang_panel = Panel.new(); lang_panel.size = Vector2(540, 390); lang_panel.position = Vector2(370, 165)
    lang_panel.add_theme_stylebox_override("panel", _panel_style()); lang_panel.visible = false; add_child(lang_panel)
    var tl := Label.new(); tl.text = "SELECT LANGUAGE / زبان / भाषा"; tl.position = Vector2(20, 20); tl.size = Vector2(500, 36)
    tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tl.add_theme_font_size_override("font_size", 22); lang_panel.add_child(tl)
    var y: float = 74.0
    for code in loc.LANGS:
        var b := Button.new(); b.text = loc.LANG_LABELS[code]; b.position = Vector2(70, y); b.size = Vector2(400, 50)
        b.add_theme_font_size_override("font_size", 20); b.add_theme_stylebox_override("normal", _btn_style())
        b.pressed.connect(func(): lang_panel.visible = false; language_picked.emit(code)); lang_panel.add_child(b); y += 60.0

func _build_lessons_modal() -> void:
    lessons_panel = Panel.new(); lessons_panel.size = Vector2(680, 480); lessons_panel.position = Vector2(300, 120)
    lessons_panel.add_theme_stylebox_override("panel", _panel_style()); lessons_panel.visible = false; add_child(lessons_panel)
    var tl := Label.new(); tl.text = "APEXDRIVE ACADEMY"; tl.position = Vector2(20, 18); tl.size = Vector2(640, 36)
    tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tl.add_theme_font_size_override("font_size", 24); lessons_panel.add_child(tl)
    var sc := ScrollContainer.new(); sc.position = Vector2(30, 68); sc.size = Vector2(620, 330); lessons_panel.add_child(sc)
    var vb := VBoxContainer.new(); vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(vb)
    for i in AcademyClass.LESSONS.size():
        var l: Dictionary = AcademyClass.LESSONS[i]; var b := Button.new(); b.name = "L_" + l["id"]; b.text = loc.tr_key(l["key"])
        b.custom_minimum_size = Vector2(590, 46); b.add_theme_font_size_override("font_size", 18); b.add_theme_stylebox_override("normal", _btn_style())
        b.pressed.connect(func(): lessons_panel.visible = false; lesson_picked.emit(i)); vb.add_child(b)
    var fr := Button.new(); fr.text = "FREE ROAM / CLOSE"; fr.position = Vector2(190, 412); fr.size = Vector2(300, 48)
    fr.add_theme_font_size_override("font_size", 18); fr.add_theme_stylebox_override("normal", _btn_style())
    fr.pressed.connect(func(): lessons_panel.visible = false; free_roam_picked.emit()); lessons_panel.add_child(fr)

func _build_result_modal() -> void:
    result_panel = Panel.new(); result_panel.size = Vector2(580, 360); result_panel.position = Vector2(350, 180)
    result_panel.add_theme_stylebox_override("panel", _panel_style()); result_panel.visible = false; add_child(result_panel)
    result_lbl = Label.new(); result_lbl.position = Vector2(24, 24); result_lbl.size = Vector2(532, 220)
    result_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; result_lbl.add_theme_font_size_override("font_size", 19); result_panel.add_child(result_lbl)
    rw_btn = Button.new(); rw_btn.text = "AD: 2X COINS"; rw_btn.position = Vector2(36, 280); rw_btn.size = Vector2(240, 52)
    rw_btn.add_theme_font_size_override("font_size", 17); rw_btn.add_theme_stylebox_override("normal", _btn_style())
    rw_btn.pressed.connect(func():
        result_panel.visible = false
        if _last_passed: reward_double_req.emit(_last_rw)
        else: reward_retry_req.emit()
    ); result_panel.add_child(rw_btn)
    var ok := Button.new(); ok.text = "CONTINUE"; ok.position = Vector2(304, 280); ok.size = Vector2(240, 52)
    ok.add_theme_font_size_override("font_size", 17); ok.add_theme_stylebox_override("normal", _btn_style())
    ok.pressed.connect(func(): result_panel.visible = false); result_panel.add_child(ok)

func refresh_labels() -> void:
    lessons_panel.layout_direction = Control.LAYOUT_DIRECTION_RTL if loc.is_rtl() else Control.LAYOUT_DIRECTION_LTR
    for i in AcademyClass.LESSONS.size():
        var l: Dictionary = AcademyClass.LESSONS[i]; var b := lessons_panel.get_node_or_null("L_" + l["id"]) as Button
        if b: b.text = "%s  [%s]" % [loc.tr_key(l["key"]), l["veh"]]

func show_result(passed: bool, score: int, title_key: String, reward: int, items: Array) -> void:
    _last_passed = passed; _last_rw = reward
    rw_btn.text = "AD: 2X COINS (+%d)" % reward if passed else "AD: INSTANT RETRY"
    var lines: String = "%s\n%s\n%s: %d/100  (+%d COINS)\n" % [loc.tr_key("pass") if passed else loc.tr_key("fail"), loc.tr_key(title_key), loc.tr_key("score"), score, reward]
    for it in items.slice(0, 3): lines += "\n- %s (-%d)" % [loc.tr_key(it["cue"]), int(it["pts"])]
    result_lbl.text = lines; result_panel.visible = true
