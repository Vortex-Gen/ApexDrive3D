extends RefCounted

static func std(col: Color, met: float, rough: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = col; m.metallic = met; m.roughness = rough
    return m

static func emit_mat(col: Color, ecol: Color, e: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = col; m.emission_enabled = true
    m.emission = ecol; m.emission_energy_multiplier = e
    return m

static func glass_mat(col: Color, alpha: float = 0.36) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = Color(col.r, col.g, col.b, alpha)
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.metallic = 0.25; m.roughness = 0.06
    return m

static func seat_mat(tan_mode: bool = false) -> StandardMaterial3D:
    var im := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
    var base := Color(0.32, 0.17, 0.09) if tan_mode else Color(0.08, 0.085, 0.095)
    var st := base.darkened(0.45)
    for y in 64:
        var rib: float = 0.92 + 0.08 * sin(float(y) * 0.78)
        for x in 64:
            var c := Color(base.r * rib, base.g * rib, base.b * rib)
            if (x == 6 or x == 58) and (y % 6 < 3): c = Color(0.55, 0.50, 0.42)
            elif y % 8 == 0: c = st
            im.set_pixel(x, y, c)
    im.generate_mipmaps()
    var m := StandardMaterial3D.new()
    m.albedo_texture = ImageTexture.create_from_image(im)
    m.roughness = 0.68; m.uv1_scale = Vector3(1.0, 2.5, 1.0)
    return m

static func disc_mat() -> StandardMaterial3D:
    var im := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
    for y in 64:
        for x in 64:
            var v := Vector2(float(x) - 31.5, float(y) - 31.5)
            var d: float = v.length() / 31.5
            if d > 0.98 or d < 0.36: im.set_pixel(x, y, Color(0, 0, 0, 0))
            elif d < 0.58: im.set_pixel(x, y, Color(0.18, 0.19, 0.21, 1.0))
            else:
                var a: float = fposmod(atan2(v.y, v.x), TAU / 10.0)
                var hole: bool = (absf(d - 0.76) < 0.06 and a < 0.16) or (absf(d - 0.87) < 0.04 and absf(a - 0.32) < 0.10)
                im.set_pixel(x, y, Color(0, 0, 0, 0) if hole else Color(0.74, 0.76, 0.79, 1.0))
    im.generate_mipmaps()
    var m := StandardMaterial3D.new()
    m.albedo_texture = ImageTexture.create_from_image(im)
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
    m.alpha_scissor_threshold = 0.5; m.cull_mode = BaseMaterial3D.CULL_DISABLED
    m.metallic = 0.92; m.roughness = 0.24
    return m

static func plate_mat() -> StandardMaterial3D:
    var im := Image.create_empty(128, 48, false, Image.FORMAT_RGBA8)
    im.fill(Color(0.95, 0.96, 0.97))
    im.fill_rect(Rect2i(0, 0, 128, 3), Color(0.08, 0.08, 0.10))
    im.fill_rect(Rect2i(0, 45, 128, 3), Color(0.08, 0.08, 0.10))
    im.fill_rect(Rect2i(0, 0, 3, 48), Color(0.08, 0.08, 0.10))
    im.fill_rect(Rect2i(125, 0, 3, 48), Color(0.08, 0.08, 0.10))
    im.fill_rect(Rect2i(3, 3, 20, 42), Color(0.06, 0.26, 0.68))
    im.fill_rect(Rect2i(6, 28, 14, 10), Color(0.95, 0.97, 1.0))
    im.generate_mipmaps()
    var m := StandardMaterial3D.new()
    m.albedo_texture = ImageTexture.create_from_image(im)
    m.roughness = 0.35; m.metallic = 0.12
    return m

static func part(p: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, no_sh: bool = false) -> MeshInstance3D:
    var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat
    mi.position = pos; mi.rotation_degrees = rot
    if no_sh: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    p.add_child(mi); return mi

static func box(p: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, no_sh: bool = false) -> MeshInstance3D:
    var bm := BoxMesh.new(); bm.size = sz; return part(p, bm, pos, mat, rot, no_sh)

static func cyl(p: Node3D, r1: float, r2: float, h: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, no_sh: bool = false, segs: int = 12) -> MeshInstance3D:
    var cm := CylinderMesh.new(); cm.top_radius = r1; cm.bottom_radius = r2; cm.height = h; cm.radial_segments = segs
    return part(p, cm, pos, mat, rot, no_sh)

static func cap(p: Node3D, r: float, h: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, no_sh: bool = false) -> MeshInstance3D:
    var cm := CapsuleMesh.new(); cm.radius = r; cm.height = h; cm.radial_segments = 10; cm.rings = 3
    return part(p, cm, pos, mat, rot, no_sh)

static func add_plate(p: Node3D, pos: Vector3, rot: Vector3, txt: String, pm: Material, is_rear: bool, sc: float = 1.0) -> void:
    box(p, Vector3(0.22 * sc, 0.088 * sc, 0.012), pos, pm, rot, true)
    var lbl := Label3D.new(); lbl.text = txt; lbl.font_size = 24; lbl.pixel_size = 0.0014 * sc
    lbl.modulate = Color(0.06, 0.06, 0.08); lbl.rotation_degrees = rot
    lbl.position = pos + Vector3((0.015 if is_rear else -0.015) * sc, 0.0, -0.009 if is_rear else 0.009)
    p.add_child(lbl)

static func add_engine(p: Node3D, trim_m: Material, alum_m: Material, chrome_m: Material, fins: int, twin: bool, pos: Vector3) -> void:
    cap(p, 0.13, 0.34, pos + Vector3(0, -0.02, -0.04), trim_m, Vector3(90, 0, 0))
    cyl(p, 0.10, 0.10, 0.24, pos + Vector3(0, -0.02, -0.04), alum_m, Vector3(0, 0, 90))
    cyl(p, 0.085, 0.085, 0.255, pos + Vector3(0, -0.04, 0.06), chrome_m, Vector3(0, 0, 90))
    var xs: Array = [0.065, -0.065] if twin else [0.0]
    for ox in xs:
        var ox_f: float = float(ox)
        cyl(p, 0.072, 0.066, 0.22, pos + Vector3(ox_f, 0.13, 0.06), trim_m, Vector3(14, 0, 0))
        for i in fins:
            var fy: float = pos.y + 0.05 + float(i) * (0.16 / maxf(1.0, float(fins)))
            box(p, Vector3(0.16, 0.009, 0.16), Vector3(pos.x + ox_f, fy, pos.z + 0.06 + (fy - pos.y) * 0.18), alum_m, Vector3(14, 0, 0))
    box(p, Vector3(0.05, 0.08, 0.12), pos + Vector3(0.13, -0.06, 0.02), trim_m)
    box(p, Vector3(0.05, 0.08, 0.12), pos + Vector3(-0.13, -0.06, 0.02), chrome_m)

static func add_shocks(p: Node3D, chrome_m: Material, trim_m: Material, accent_m: Material, twin: bool) -> void:
    if twin:
        for sx in [0.145, -0.145]:
            cyl(p, 0.014, 0.014, 0.38, Vector3(sx, 0.54, -0.60), chrome_m, Vector3(29, 0, 0))
            for k in 5:
                cyl(p, 0.028, 0.028, 0.016, Vector3(sx, 0.44 + float(k) * 0.048, -0.65 + float(k) * 0.027), trim_m, Vector3(29, 0, 0), false, 8)
    else:
        cyl(p, 0.032, 0.032, 0.28, Vector3(0, 0.52, -0.34), accent_m, Vector3(-35, 0, 0), false, 8)
