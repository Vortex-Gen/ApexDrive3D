extends Node

var bill_mat: StandardMaterial3D
var _slides: Array = []
var _idx: int = 0; var _t: float = 0.0

func setup(b_mat: StandardMaterial3D) -> void:
    bill_mat = b_mat
    var palettes := [
        [Color(0.08, 0.16, 0.30), Color(0.95, 0.72, 0.18), Color(0.20, 0.85, 1.0)],
        [Color(0.16, 0.08, 0.24), Color(0.95, 0.28, 0.52), Color(0.96, 0.92, 0.80)],
        [Color(0.06, 0.22, 0.16), Color(0.22, 0.95, 0.52), Color(0.95, 0.85, 0.25)],
    ]
    for p in palettes:
        var im := Image.create_empty(256, 128, false, Image.FORMAT_RGBA8)
        im.fill(p[0]); im.fill_rect(Rect2i(10, 10, 236, 108), (p[0] as Color).lightened(0.08))
        im.fill_rect(Rect2i(18, 22, 220, 20), p[1]); im.fill_rect(Rect2i(18, 56, 140, 12), p[2])
        im.fill_rect(Rect2i(18, 80, 180, 12), Color(0.9, 0.94, 0.98, 0.85)); im.generate_mipmaps()
        _slides.append(ImageTexture.create_from_image(im))
    if bill_mat and not _slides.is_empty(): bill_mat.albedo_texture = _slides[0]

func step(delta: float) -> void:
    if not bill_mat or _slides.is_empty(): return
    _t += delta
    if _t >= 20.0:
        _t = 0.0; _idx = (_idx + 1) % _slides.size()
        bill_mat.albedo_texture = _slides[_idx]
