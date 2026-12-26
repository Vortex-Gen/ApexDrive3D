extends Panel

var lbl: Label; var world_ref; var _t: float = 0.0

func _ready() -> void:
    size = Vector2(280, 96); position = Vector2(182, 134); visible = false
    var s := StyleBoxFlat.new(); s.bg_color = Color(0.04, 0.06, 0.10, 0.84); s.border_color = Color(0.2, 0.95, 0.55, 0.65)
    s.set_border_width_all(2); s.set_corner_radius_all(10); add_theme_stylebox_override("panel", s)
    lbl = Label.new(); lbl.position = Vector2(12, 8); lbl.add_theme_font_size_override("font_size", 14); add_child(lbl)

func _process(delta: float) -> void:
    if not visible: return
    _t += delta
    if _t < 0.25: return
    _t = 0.0
    var fps: int = int(Engine.get_frames_per_second())
    var dc: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
    var tris: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
    var mem: float = float(OS.get_static_memory_usage()) / 1048576.0
    var ch: int = world_ref.chunks.size() if world_ref else 0
    lbl.text = "FPS: %d  |  CHUNKS: %d\nDRAW CALLS: %d\nTRIS: %dk  |  RAM: %.1f MB" % [fps, ch, dc, tris / 1000, mem]
    lbl.add_theme_color_override("font_color", Color(0.25, 1.0, 0.5) if fps >= 50 else (Color(1.0, 0.8, 0.2) if fps >= 35 else Color(1.0, 0.25, 0.2)))
