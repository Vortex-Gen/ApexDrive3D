extends RefCounted

var paint_mat: StandardMaterial3D
var trim_mat: StandardMaterial3D
var chrome_mat: StandardMaterial3D
var glass_mat: StandardMaterial3D
var lens_mat: StandardMaterial3D
var brake_mat: StandardMaterial3D
var rev_mat: StandardMaterial3D
var ind_l_mat: StandardMaterial3D
var ind_r_mat: StandardMaterial3D
var dash_ind_l: StandardMaterial3D
var dash_ind_r: StandardMaterial3D
var seat_mat: StandardMaterial3D
var pbr

func _init(pbr_ref) -> void:
    pbr = pbr_ref
    paint_mat = _make_paint_mat()
    trim_mat = _std(Color(0.07, 0.075, 0.09), 0.15, 0.76)
    chrome_mat = _std(Color(0.86, 0.89, 0.92), 0.95, 0.12)
    seat_mat = _std(Color(0.18, 0.19, 0.22), 0.05, 0.82)

    glass_mat = StandardMaterial3D.new()
    glass_mat.albedo_color = Color(0.58, 0.76, 0.88, 0.16)
    glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass_mat.metallic = 0.55
    glass_mat.roughness = 0.06
    glass_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

    lens_mat = _emit(Color(0.95, 0.98, 1.0), Color(0.92, 0.96, 1.0), 1.6)
    brake_mat = _emit(Color(0.65, 0.04, 0.04), Color(1.0, 0.08, 0.06), 0.45)
    rev_mat = _emit(Color(0.85, 0.88, 0.92), Color(1.0, 1.0, 1.0), 0.0)
    ind_l_mat = _emit(Color(0.55, 0.32, 0.02), Color(1.0, 0.54, 0.0), 0.0)
    ind_r_mat = ind_l_mat.duplicate()
    dash_ind_l = _emit(Color(0.08, 0.25, 0.10), Color(0.15, 1.0, 0.35), 0.0)
    dash_ind_r = dash_ind_l.duplicate()

func _std(col: Color, met: float, rough: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = col; m.metallic = met; m.roughness = rough
    return m

func _emit(col: Color, ecol: Color, e: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = col; m.emission_enabled = true; m.emission = ecol; m.emission_energy_multiplier = e
    return m

func _make_paint_mat() -> StandardMaterial3D:
    var im := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
    for y in 256:
        var t: float = float(y) / 255.0
        var fade: float = lerpf(1.12, 0.68, t)
        var seam: float = 0.72 if (y == 64 or y == 192) else 1.0
        var c := Color(0.07 * fade * seam, 0.32 * fade * seam, 0.66 * fade * seam, 1.0)
        for x in 256:
            var xs: float = 0.75 if (x == 128) else 1.0
            im.set_pixel(x, y, Color(c.r * xs, c.g * xs, c.b * xs, 1.0))
    im.generate_mipmaps()
    var m := StandardMaterial3D.new()
    m.albedo_texture = ImageTexture.create_from_image(im)
    m.metallic = 0.78; m.roughness = 0.17
    m.rim_enabled = true; m.rim = 0.28; m.rim_tint = 0.45
    m.uv1_triplanar = true; m.uv1_scale = Vector3(0.32, 0.55, 0.32)
    return m

func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, no_sh: bool = false) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.mesh = mesh; mi.material_override = mat; mi.position = pos; mi.rotation_degrees = rot
    if no_sh: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(mi)
    return mi

func _box(p: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, no_sh: bool = false) -> MeshInstance3D:
    var bm := BoxMesh.new(); bm.size = sz
    return _part(p, bm, pos, mat, rot, no_sh)

func _cyl(p: Node3D, r1: float, r2: float, h: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, no_sh: bool = false) -> MeshInstance3D:
    var cm := CylinderMesh.new(); cm.top_radius = r1; cm.bottom_radius = r2; cm.height = h
    return _part(p, cm, pos, mat, rot, no_sh)

func build_sedan(car: Node3D) -> Dictionary:
    var root := Node3D.new(); root.name = "BodyRoot"; car.add_child(root)
    # Sculpted exterior fenders, side fade rocker panels, hood, trunk, spoiler, exhausts
    _box(root, Vector3(1.94, 0.16, 4.48), Vector3(0, 0.25, 0.0), trim_mat)
    _box(root, Vector3(1.98, 0.08, 2.35), Vector3(0, 0.19, 0.0), trim_mat)
    for sx in [0.92, -0.92]:
        _box(root, Vector3(0.14, 0.44, 4.38), Vector3(sx, 0.48, 0.0), paint_mat)
        _box(root, Vector3(0.18, 0.13, 0.94), Vector3(sx * 1.02, 0.62, 1.38), paint_mat)
        _box(root, Vector3(0.18, 0.13, 0.94), Vector3(sx * 1.02, 0.62, -1.36), paint_mat)
    # Floorpan, Nose, Sloped Hood + Dual Creases, Grille, Rear Deck & Lip Spoiler
    _box(root, Vector3(1.78, 0.14, 4.30), Vector3(0, 0.28, 0.0), trim_mat)
    _box(root, Vector3(1.78, 0.13, 1.50), Vector3(0, 0.72, 1.48), paint_mat, Vector3(6.5, 0, 0))
    _box(root, Vector3(0.08, 0.04, 1.36), Vector3(0.46, 0.79, 1.48), paint_mat, Vector3(6.5, 0, 0))
    _box(root, Vector3(0.08, 0.04, 1.36), Vector3(-0.46, 0.79, 1.48), paint_mat, Vector3(6.5, 0, 0))
    _box(root, Vector3(1.86, 0.28, 0.34), Vector3(0, 0.43, 2.22), paint_mat, Vector3(10, 0, 0))
    _box(root, Vector3(1.20, 0.18, 0.10), Vector3(0, 0.40, 2.35), trim_mat)
    _box(root, Vector3(1.14, 0.03, 0.12), Vector3(0, 0.44, 2.36), chrome_mat)
    _box(root, Vector3(1.78, 0.22, 0.92), Vector3(0, 0.72, -1.78), paint_mat, Vector3(-4, 0, 0))
    _box(root, Vector3(1.68, 0.05, 0.18), Vector3(0, 0.85, -2.18), trim_mat, Vector3(8, 0, 0))
    _box(root, Vector3(1.52, 0.15, 0.20), Vector3(0, 0.24, -2.24), trim_mat)
    _cyl(root, 0.055, 0.055, 0.18, Vector3(0.55, 0.21, -2.30), chrome_mat, Vector3(90, 0, 0))
    _cyl(root, 0.055, 0.055, 0.18, Vector3(-0.55, 0.21, -2.30), chrome_mat, Vector3(90, 0, 0))
    var pm_pl := _std(Color(0.92, 0.92, 0.90), 0.1, 0.5)
    _box(root, Vector3(0.46, 0.12, 0.04), Vector3(0, 0.28, 2.37), pm_pl)
    _box(root, Vector3(0.46, 0.12, 0.04), Vector3(0, 0.46, -2.28), pm_pl)
    return _build_cabin_and_lights(car, root)
func _build_cabin_and_lights(car: Node3D, root: Node3D) -> Dictionary:
    # Spacious Cabin Roof (1.58m wide, y=1.32m), Pillars, Side Mirrors, Handles, Shark-fin Antenna
    _box(root, Vector3(1.58, 0.07, 1.48), Vector3(0, 1.32, -0.35), paint_mat)
    _box(root, Vector3(0.08, 0.04, 0.18), Vector3(0, 1.37, -0.92), trim_mat, Vector3(-18, 0, 0))
    _box(root, Vector3(1.54, 0.02, 0.92), Vector3(0, 1.04, 0.72), glass_mat, Vector3(38, 0, 0), true)
    _box(root, Vector3(1.50, 0.02, 0.96), Vector3(0, 1.04, -1.42), glass_mat, Vector3(-30, 0, 0), true)
    for sx in [0.79, -0.79]:
        _box(root, Vector3(0.07, 0.07, 0.96), Vector3(sx, 1.04, 0.72), trim_mat, Vector3(38, 0, 0))
        _box(root, Vector3(0.08, 0.56, 0.11), Vector3(sx, 1.04, -0.35), trim_mat)
        _box(root, Vector3(0.08, 0.07, 0.98), Vector3(sx, 1.04, -1.42), trim_mat, Vector3(-30, 0, 0))
        _box(root, Vector3(0.02, 0.40, 1.36), Vector3(sx * 0.99, 1.04, -0.35), glass_mat, Vector3.ZERO, true)
        _box(root, Vector3(0.24, 0.11, 0.15), Vector3(sx * 1.24, 0.80, 0.58), paint_mat)
        _box(root, Vector3(0.04, 0.04, 0.22), Vector3(sx * 1.24, 0.56, 0.10), chrome_mat)
        _box(root, Vector3(0.04, 0.04, 0.22), Vector3(sx * 1.24, 0.56, -0.70), chrome_mat)
        # Interior Door Panels + Armrests
        _box(root, Vector3(0.06, 0.44, 1.55), Vector3(sx * 1.04, 0.58, -0.10), pbr.dash_leather, Vector3.ZERO, true)
        _box(root, Vector3(0.11, 0.07, 0.65), Vector3(sx * 0.96, 0.64, 0.02), trim_mat, Vector3.ZERO, true)
    # Windshield Wiper Blades + Headlights / Taillights / Indicators + Contact Shadow
    _box(root, Vector3(0.56, 0.025, 0.03), Vector3(0.24, 0.80, 1.04), trim_mat, Vector3(0, -14, 0), true)
    _box(root, Vector3(0.56, 0.025, 0.03), Vector3(-0.32, 0.80, 1.04), trim_mat, Vector3(0, -14, 0), true)
    for sx in [0.65, -0.65]:
        _box(root, Vector3(0.38, 0.10, 0.10), Vector3(sx, 0.55, 2.26), lens_mat)
        _box(root, Vector3(0.42, 0.10, 0.08), Vector3(sx, 0.60, -2.26), brake_mat)
        _box(root, Vector3(0.16, 0.05, 0.08), Vector3(sx * 0.72, 0.53, -2.26), rev_mat)
    _box(root, Vector3(0.95, 0.03, 0.07), Vector3(0, 0.63, -2.26), brake_mat)
    for zp in [2.24, -2.24]:
        _box(root, Vector3(0.12, 0.08, 0.08), Vector3(0.86, 0.54, zp), ind_l_mat)
        _box(root, Vector3(0.12, 0.08, 0.08), Vector3(-0.86, 0.54, zp), ind_r_mat)
    var hl := SpotLight3D.new(); hl.position = Vector3(0.62, 0.56, 2.32); hl.rotation_degrees = Vector3(-4, 180, 0)
    hl.spot_range = 44.0; hl.spot_angle = 32.0; hl.light_energy = 0.0; root.add_child(hl)
    var hr: SpotLight3D = hl.duplicate(); hr.position.x = -0.62; root.add_child(hr)

    var sh_img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
    for y in 64:
        for x in 64:
            var d := Vector2((x - 31.5) / 28.0, (y - 31.5) / 30.0).length()
            sh_img.set_pixel(x, y, Color(0, 0, 0, clampf(1.0 - smoothstep(0.32, 1.0, d), 0.0, 1.0) * 0.68))
    var sh_m := StandardMaterial3D.new(); sh_m.albedo_texture = ImageTexture.create_from_image(sh_img)
    sh_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sh_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var pm := PlaneMesh.new(); pm.size = Vector2(2.45, 5.0); _part(root, pm, Vector3(0, 0.06, 0), sh_m, Vector3.ZERO, true)

    # Sculpted Front Seats & Headrests
    for sx in [0.38, -0.38]:
        _box(root, Vector3(0.50, 0.14, 0.50), Vector3(sx, 0.44, -0.18), seat_mat, Vector3(-6, 0, 0), true)
        _box(root, Vector3(0.48, 0.58, 0.14), Vector3(sx, 0.72, -0.44), seat_mat, Vector3(-14, 0, 0), true)
        _box(root, Vector3(0.24, 0.20, 0.10), Vector3(sx, 1.06, -0.50), seat_mat, Vector3(-10, 0, 0), true)
    # Dashboard Cowl, Center Console, GPS Screen, Rear-view Mirror, Gauges & RPM Needle
    var cab := Node3D.new(); root.add_child(cab)
    _box(cab, Vector3(1.56, 0.26, 0.52), Vector3(0, 0.78, 0.80), pbr.dash_leather, Vector3.ZERO, true)
    _box(cab, Vector3(0.56, 0.14, 0.44), Vector3(0.38, 0.90, 0.74), pbr.dash_leather, Vector3.ZERO, true)
    _box(cab, Vector3(0.30, 0.22, 1.25), Vector3(0, 0.50, 0.20), pbr.dash_leather, Vector3.ZERO, true)
    var gps := _emit(Color(0.06, 0.18, 0.28), Color(0.18, 0.58, 0.85), 0.7)
    _box(cab, Vector3(0.24, 0.14, 0.03), Vector3(0, 0.86, 0.56), gps, Vector3(-14, 0, 0), true)
    _box(cab, Vector3(0.24, 0.05, 0.04), Vector3(0, 1.18, 0.46), trim_mat, Vector3.ZERO, true)
    _box(cab, Vector3(0.42, 0.13, 0.03), Vector3(0.38, 0.86, 0.57), trim_mat, Vector3.ZERO, true)
    var dial_m := _emit(Color(0.1, 0.5, 0.8), Color(0.3, 0.82, 1.0), 1.3)
    for dx in [0.27, 0.49]:
        var tm := TorusMesh.new(); tm.inner_radius = 0.042; tm.outer_radius = 0.050
        _part(cab, tm, Vector3(dx, 0.86, 0.55), dial_m, Vector3(90, 0, 0), true)
    var rpm_piv := Node3D.new(); rpm_piv.position = Vector3(0.49, 0.86, 0.545); cab.add_child(rpm_piv)
    _box(rpm_piv, Vector3(0.008, 0.038, 0.008), Vector3(0, 0.016, 0), _emit(Color(1, 0.2, 0.1), Color(1, 0.2, 0.1), 2.0), Vector3.ZERO, true)
    _box(cab, Vector3(0.025, 0.018, 0.01), Vector3(0.31, 0.90, 0.55), dash_ind_l, Vector3.ZERO, true)
    _box(cab, Vector3(0.025, 0.018, 0.01), Vector3(0.45, 0.90, 0.55), dash_ind_r, Vector3.ZERO, true)
    var dash_lbl := Label3D.new(); dash_lbl.text = "000\n1"; dash_lbl.font_size = 30; dash_lbl.pixel_size = 0.0020
    dash_lbl.modulate = Color(0.5, 0.92, 1.0); dash_lbl.position = Vector3(0.38, 0.86, 0.545)
    dash_lbl.rotation_degrees = Vector3(0, 180, 0); cab.add_child(dash_lbl)
    return _build_controls_and_driver(cab, root, hl, hr, rpm_piv, dash_lbl)
func _build_controls_and_driver(cab: Node3D, root: Node3D, hl: SpotLight3D, hr: SpotLight3D, rpm_piv: Node3D, dash_lbl: Label3D) -> Dictionary:
    # Multi-spoke Steering Wheel (wide view, clear below eye line)
    _cyl(cab, 0.036, 0.046, 0.30, Vector3(0.38, 0.80, 0.44), trim_mat, Vector3(72, 0, 0), true)
    var sw := Node3D.new(); sw.position = Vector3(0.38, 0.84, 0.32); sw.rotation_degrees = Vector3(-18, 0, 0); cab.add_child(sw)
    var rim := TorusMesh.new(); rim.inner_radius = 0.14; rim.outer_radius = 0.172
    _part(sw, rim, Vector3.ZERO, pbr.dash_leather, Vector3(90, 0, 0), true)
    _cyl(sw, 0.056, 0.056, 0.04, Vector3.ZERO, trim_mat, Vector3(90, 0, 0), true)
    _box(sw, Vector3(0.28, 0.032, 0.02), Vector3.ZERO, chrome_mat, Vector3.ZERO, true)
    _box(sw, Vector3(0.035, 0.14, 0.02), Vector3(0, -0.07, 0), chrome_mat, Vector3.ZERO, true)
    _box(sw, Vector3(0.026, 0.034, 0.038), Vector3(0, 0.155, 0), brake_mat, Vector3.ZERO, true)

    # Animated Gear Shifter + Handbrake Lever + Clutch/Brake/Gas Pedals
    _box(cab, Vector3(0.14, 0.04, 0.18), Vector3(0.03, 0.62, 0.25), trim_mat, Vector3.ZERO, true)
    var gear_piv := Node3D.new(); gear_piv.position = Vector3(0.03, 0.63, 0.25); cab.add_child(gear_piv)
    _cyl(gear_piv, 0.014, 0.018, 0.18, Vector3(0, 0.09, 0), chrome_mat, Vector3.ZERO, true)
    _part(gear_piv, SphereMesh.new(), Vector3(0, 0.19, 0), pbr.dash_leather, Vector3.ZERO, true).scale = Vector3(0.032, 0.032, 0.032)
    var hb_piv := Node3D.new(); hb_piv.position = Vector3(-0.08, 0.62, 0.04); cab.add_child(hb_piv)
    _box(hb_piv, Vector3(0.035, 0.04, 0.20), Vector3(0, 0.02, 0.09), trim_mat, Vector3(-12, 0, 0), true)

    var ped_c := _box(cab, Vector3(0.065, 0.09, 0.02), Vector3(0.50, 0.44, 0.72), chrome_mat, Vector3(25, 0, 0), true)
    var ped_b := _box(cab, Vector3(0.08, 0.09, 0.02), Vector3(0.38, 0.44, 0.72), chrome_mat, Vector3(25, 0, 0), true)
    var ped_g := _box(cab, Vector3(0.055, 0.12, 0.02), Vector3(0.26, 0.43, 0.73), chrome_mat, Vector3(30, 0, 0), true)

    # Driver ("Admi"): Torso, Head (hidden in cockpit cam), Hands on Steering Wheel & Gear Shift!
    var jacket := _std(Color(0.16, 0.20, 0.28), 0.1, 0.85)
    var skin := _std(Color(0.76, 0.56, 0.44), 0.0, 0.7)
    _box(root, Vector3(0.36, 0.44, 0.20), Vector3(0.38, 0.76, -0.26), jacket, Vector3(-12, 0, 0), true)
    var head := Node3D.new(); head.position = Vector3(0.38, 1.09, -0.28); root.add_child(head)
    var hm := SphereMesh.new(); hm.radius = 0.11; _part(head, hm, Vector3.ZERO, skin, Vector3.ZERO, true)
    var hand_l := _box(sw, Vector3(0.05, 0.09, 0.05), Vector3(0.15, 0.02, -0.02), skin, Vector3.ZERO, true)
    var hand_r := _box(sw, Vector3(0.05, 0.09, 0.05), Vector3(-0.15, 0.02, -0.02), skin, Vector3.ZERO, true)
    _cyl(root, 0.045, 0.055, 0.42, Vector3(0.55, 0.84, 0.02), jacket, Vector3(72, 0, 10), true)
    _cyl(root, 0.045, 0.055, 0.42, Vector3(0.21, 0.84, 0.02), jacket, Vector3(72, 0, -10), true)

    return {
        "body_root": root, "steer_wheel": sw, "dash_lbl": dash_lbl, "rpm_piv": rpm_piv,
        "gear_piv": gear_piv, "hb_piv": hb_piv, "ped_c": ped_c, "ped_b": ped_b, "ped_g": ped_g,
        "driver_head": head, "hand_l": hand_l, "hand_r": hand_r,
        "head_l": hl, "head_r": hr, "brake_mat": brake_mat, "rev_mat": rev_mat,
        "ind_l_mat": ind_l_mat, "ind_r_mat": ind_r_mat, "dash_ind_l": dash_ind_l, "dash_ind_r": dash_ind_r,
    }

func attach_wheel_visual(w: Node3D) -> void:
    _cyl(w, 0.36, 0.36, 0.25, Vector3.ZERO, pbr.tire_rubber, Vector3(0, 0, 90))
    _cyl(w, 0.24, 0.24, 0.26, Vector3.ZERO, trim_mat, Vector3(0, 0, 90))
    _cyl(w, 0.16, 0.16, 0.265, Vector3.ZERO, chrome_mat, Vector3(0, 0, 90))
    _cyl(w, 0.06, 0.06, 0.28, Vector3.ZERO, trim_mat, Vector3(0, 0, 90))
    for i in 5:
        var ang := deg_to_rad(i * 72.0)
        _box(w, Vector3(0.26, 0.04, 0.18), Vector3(0, cos(ang) * 0.11, sin(ang) * 0.11), chrome_mat, Vector3(i * 72.0, 0, 0))
    _box(w, Vector3(0.06, 0.09, 0.08), Vector3(0.06, 0.11, -0.10), brake_mat)
