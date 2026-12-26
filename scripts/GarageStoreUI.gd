extends CanvasLayer

signal vehicle_picked(is_bike: bool, id: String)
signal tuning_changed(id: String, t: Dictionary)
signal test_drive_req(is_bike: bool, id: String)

const SpecClass = preload("res://scripts/VehicleSpec.gd")
var loc; var panel: Panel; var coins_lbl: Label; var stats_lbl: Label; var dyno_bar: ProgressBar
var list_box: VBoxContainer; var act_btn: Button; var td_btn: Button; var stg_btn: Button; var susp_btn: Button
var tab_bike: bool = false; var sel_id: String = "SEDAN"; var cur_car: String = "SEDAN"; var cur_bike: String = "SBK"
var _dyno_t: float = 0.0; var _dyno_on: bool = false

func setup(loc_mgr) -> void:
    loc = loc_mgr; layer = 5
    panel = Panel.new(); panel.size = Vector2(860, 540); panel.position = Vector2(210, 90); panel.visible = false
    panel.add_theme_stylebox_override("panel", _sty(Color(0.05, 0.07, 0.12, 0.94), Color(0.32, 0.72, 1.0, 0.8), 2, 16)); add_child(panel)
    var tl := Label.new(); tl.text = "APEX GARAGE & DEALERSHIP"; tl.position = Vector2(24, 16); tl.add_theme_font_size_override("font_size", 22); panel.add_child(tl)
    coins_lbl = Label.new(); coins_lbl.position = Vector2(400, 18); coins_lbl.add_theme_font_size_override("font_size", 20)
    coins_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.22)); panel.add_child(coins_lbl)
    _mk_btn(panel, "CARS (8)", Vector2(24, 62), Vector2(145, 40), func(): tab_bike = false; _refresh())
    _mk_btn(panel, "BIKES (6)", Vector2(178, 62), Vector2(145, 40), func(): tab_bike = true; _refresh())
    _mk_btn(panel, "CLOSE", Vector2(730, 14), Vector2(108, 42), func(): panel.visible = false)
    var sc := ScrollContainer.new(); sc.position = Vector2(24, 114); sc.size = Vector2(300, 400); panel.add_child(sc)
    list_box = VBoxContainer.new(); list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(list_box)
    stats_lbl = Label.new(); stats_lbl.position = Vector2(350, 74); stats_lbl.size = Vector2(480, 140)
    stats_lbl.add_theme_font_size_override("font_size", 18); panel.add_child(stats_lbl)
    var px: float = 350.0
    for i in SpecClass.PAINTS.size():
        var p: Dictionary = SpecClass.PAINTS[i]
        var pb := _mk_btn(panel, p["name"], Vector2(px, 224), Vector2(76, 36), func(): _set_paint(i))
        pb.add_theme_stylebox_override("normal", _sty(p["col"], Color.WHITE, 1, 8)); px += 82.0
    stg_btn = _mk_btn(panel, "STAGE 0", Vector2(350, 278), Vector2(236, 44), _on_stage)
    susp_btn = _mk_btn(panel, "SUSP: STOCK", Vector2(598, 278), Vector2(236, 44), _on_susp)
    dyno_bar = ProgressBar.new(); dyno_bar.position = Vector2(350, 340); dyno_bar.size = Vector2(484, 24); dyno_bar.max_value = 600.0; panel.add_child(dyno_bar)
    _mk_btn(panel, "RUN DYNO TEST", Vector2(350, 376), Vector2(236, 44), func(): _dyno_on = true; _dyno_t = 0.0)
    td_btn = _mk_btn(panel, "AD: 15M TEST DRIVE", Vector2(598, 376), Vector2(236, 44), func(): panel.visible = false; test_drive_req.emit(tab_bike, sel_id))
    act_btn = _mk_btn(panel, "EQUIP", Vector2(350, 444), Vector2(484, 58), _on_buy_or_equip)

func _sty(bg: Color, bd: Color, bw: int, rad: int) -> StyleBoxFlat:
    var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = bd; s.set_border_width_all(bw); s.set_corner_radius_all(rad); return s
func _mk_btn(p: Node, txt: String, pos: Vector2, sz: Vector2, cb: Callable) -> Button:
    var b := Button.new(); b.text = txt; b.position = pos; b.size = sz; b.add_theme_font_size_override("font_size", 15)
    b.add_theme_stylebox_override("normal", _sty(Color(0.11, 0.19, 0.32, 0.95), Color(0.35, 0.75, 1.0, 0.65), 2, 10))
    b.pressed.connect(cb); p.add_child(b); return b
func open_store(is_b: bool, c_id: String, b_id: String) -> void:
    tab_bike = is_b; cur_car = c_id; cur_bike = b_id; sel_id = b_id if is_b else c_id; _refresh(); panel.visible = true

func _refresh() -> void:
    coins_lbl.text = "COINS: %d  |  XP: %d" % [loc.coins, loc.xp]
    for ch in list_box.get_children(): ch.queue_free()
    var order: Array = SpecClass.BIKE_ORDER if tab_bike else SpecClass.CAR_ORDER
    if not (sel_id in order): sel_id = order[0]
    for id: String in order:
        var sp: Dictionary = SpecClass.get_bike(id) if tab_bike else SpecClass.get_car(id)
        var owned: bool = loc.is_unlocked(id)
        var b := Button.new(); b.custom_minimum_size = Vector2(280, 46); b.add_theme_font_size_override("font_size", 15)
        b.text = "%s  [%s]" % [sp["name"], "OWNED" if owned else ("%d C" % int(sp["price"]))]
        b.pressed.connect(func(): sel_id = id; _update_detail())
        list_box.add_child(b)
    _update_detail()

func _update_detail() -> void:
    var sp: Dictionary = SpecClass.get_bike(sel_id) if tab_bike else SpecClass.get_car(sel_id)
    var t: Dictionary = loc.get_tuning(sel_id); var stg: int = int(t.get("stage", 0)); var sh: float = float(t.get("susp_h", 0.0))
    var hp: int = int((float(sp["torque"]) * (1.0 + stg * 0.16)) * (0.28 if tab_bike else 0.19))
    stats_lbl.text = "%s\nMASS: %d KG  |  TORQUE: %d NM  |  EST HP: %d\nGRIP: %.1f  |  MAX RPM: %d" % [sp["name"].to_upper(), int(sp["mass"]), int(sp["torque"]), hp, float(sp["grip"]), int(sp["max_rpm"])]
    var owned: bool = loc.is_unlocked(sel_id)
    stg_btn.text = "ENGINE STAGE %d -> %d (%d C)" % [stg, stg + 1, (stg + 1) * 250] if stg < 3 else "ENGINE: STAGE 3 MAX"
    susp_btn.text = "SUSP: %s" % ("LOW" if sh < -0.02 else ("LIFT" if sh > 0.02 else "STOCK"))
    dyno_bar.value = float(hp); td_btn.visible = not owned
    act_btn.text = "EQUIP VEHICLE" if owned else "BUY FOR %d COINS" % int(sp["price"])

func _set_paint(pi: int) -> void:
    if not loc.is_unlocked(sel_id): return
    var t: Dictionary = loc.get_tuning(sel_id); t["paint_i"] = pi; loc.set_tuning(sel_id, t); tuning_changed.emit(sel_id, t)

func _on_stage() -> void:
    if not loc.is_unlocked(sel_id): return
    var t: Dictionary = loc.get_tuning(sel_id); var stg: int = int(t.get("stage", 0))
    var cost: int = (stg + 1) * 250
    if stg < 3 and loc.coins >= cost:
        loc.coins -= cost; t["stage"] = stg + 1; loc.set_tuning(sel_id, t); tuning_changed.emit(sel_id, t); _refresh()

func _on_susp() -> void:
    if not loc.is_unlocked(sel_id): return
    var t: Dictionary = loc.get_tuning(sel_id); var sh: float = float(t.get("susp_h", 0.0))
    t["susp_h"] = -0.05 if sh == 0.0 else (0.06 if sh < 0.0 else 0.0)
    loc.set_tuning(sel_id, t); tuning_changed.emit(sel_id, t); _update_detail()

func _on_buy_or_equip() -> void:
    var sp: Dictionary = SpecClass.get_bike(sel_id) if tab_bike else SpecClass.get_car(sel_id)
    if loc.is_unlocked(sel_id):
        panel.visible = false; vehicle_picked.emit(tab_bike, sel_id); return
    var cost: int = int(sp["price"])
    if loc.coins >= cost:
        loc.coins -= cost; loc.unlock_veh(sel_id); _refresh()

func _process(delta: float) -> void:
    if not _dyno_on: return
    _dyno_t += delta * 2.2
    var sp: Dictionary = SpecClass.get_bike(sel_id) if tab_bike else SpecClass.get_car(sel_id)
    var stg: int = int(loc.get_tuning(sel_id).get("stage", 0))
    var max_hp: float = (float(sp["torque"]) * (1.0 + stg * 0.16)) * (0.28 if tab_bike else 0.19)
    dyno_bar.value = sin(minf(_dyno_t, PI * 0.5)) * max_hp
    if _dyno_t >= PI * 0.5: _dyno_on = false
