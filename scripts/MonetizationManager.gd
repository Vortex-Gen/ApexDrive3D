extends CanvasLayer

signal rewarded_granted(placement: String)

var panel: Panel
var title_lbl: Label
var desc_lbl: Label
var act_btn: Button
var _pending_cb: Callable
var _pending_place: String = ""
var _sim_active: bool = false
var _sim_t: float = 0.0
var vip_free_pass: bool = false

func _ready() -> void:
    layer = 6
    panel = Panel.new()
    panel.size = Vector2(520, 260)
    panel.position = Vector2(380, 230)
    panel.visible = false
    var ps := StyleBoxFlat.new()
    ps.bg_color = Color(0.05, 0.08, 0.14, 0.94)
    ps.border_color = Color(1.0, 0.82, 0.22, 0.85)
    ps.set_border_width_all(2)
    ps.set_corner_radius_all(14)
    panel.add_theme_stylebox_override("panel", ps)
    add_child(panel)
    title_lbl = Label.new()
    title_lbl.position = Vector2(20, 20)
    title_lbl.size = Vector2(480, 36)
    title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_lbl.add_theme_font_size_override("font_size", 22)
    title_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
    panel.add_child(title_lbl)
    desc_lbl = Label.new()
    desc_lbl.position = Vector2(24, 72)
    desc_lbl.size = Vector2(472, 84)
    desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
    desc_lbl.add_theme_font_size_override("font_size", 18)
    panel.add_child(desc_lbl)
    act_btn = Button.new()
    act_btn.text = "WATCH REWARDED AD"
    act_btn.position = Vector2(40, 180)
    act_btn.size = Vector2(240, 52)
    act_btn.add_theme_font_size_override("font_size", 16)
    act_btn.pressed.connect(_on_watch)
    panel.add_child(act_btn)
    var cls := Button.new()
    cls.text = "NO THANKS"
    cls.position = Vector2(300, 180)
    cls.size = Vector2(180, 52)
    cls.add_theme_font_size_override("font_size", 16)
    cls.pressed.connect(_on_close_pressed)
    panel.add_child(cls)

func _on_close_pressed() -> void:
    if not _sim_active:
        panel.visible = false

func prompt_reward(placement: String, title: String, desc: String, cb: Callable) -> void:
    _pending_place = placement
    _pending_cb = cb
    if vip_free_pass:
        _grant_now()
        return
    title_lbl.text = title
    desc_lbl.text = desc
    act_btn.disabled = false
    act_btn.text = "WATCH AD (FREE)"
    panel.visible = true

func request_rewarded(placement: String, cb: Callable) -> void:
    _pending_place = placement
    _pending_cb = cb
    _on_watch()

func _on_watch() -> void:
    if Engine.has_singleton("AdMob"):
        Engine.get_singleton("AdMob").call("show_rewarded")
        _grant_now()
        return
    _sim_active = true
    _sim_t = 1.6
    act_btn.disabled = true
    panel.visible = true

func _process(delta: float) -> void:
    if not _sim_active:
        return
    _sim_t -= delta
    desc_lbl.text = "SPONSORED REWARD IN %.1fs..." % maxf(0.0, _sim_t)
    if _sim_t <= 0.0:
        _sim_active = false
        _grant_now()

func _grant_now() -> void:
    panel.visible = false
    if _pending_cb.is_valid():
        _pending_cb.call()
    rewarded_granted.emit(_pending_place)
