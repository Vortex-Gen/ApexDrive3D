extends MeshInstance3D

var _mat: StandardMaterial3D

func _ready() -> void:
    var im := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
    for y in 64:
        var v: float = float(y) / 63.0
        for x in 64:
            var u: float = absf(float(x) - 31.5) / 31.5
            var spread: float = lerpf(0.22, 0.96, v)
            var a: float = clampf(1.0 - smoothstep(spread * 0.4, spread, u), 0.0, 1.0) * sin(v * PI) * (1.0 - v * 0.45)
            im.set_pixel(x, y, Color(1.0, 0.95, 0.82, a * 0.42))
    im.generate_mipmaps()
    _mat = StandardMaterial3D.new(); _mat.albedo_texture = ImageTexture.create_from_image(im)
    _mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
    _mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var pm := PlaneMesh.new(); pm.size = Vector2(7.5, 22.0); mesh = pm; material_override = _mat
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    position = Vector3(0, 0.14, 13.0); visible = false

func update_mode(light_mode: int) -> void:
    visible = light_mode > 0
    if not visible: return
    scale = Vector3(1.0, 1.0, 1.0) if light_mode == 1 else Vector3(1.25, 1.0, 1.65)
    position.z = 12.5 if light_mode == 1 else 19.5
    _mat.albedo_color.a = 0.55 if light_mode == 1 else 0.95
