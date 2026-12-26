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
var pbr

func _init(pbr_ref) -> void:
    pbr = pbr_ref
    paint_mat = StandardMaterial3D.new()
    paint_mat.albedo_color = Color(0.06, 0.28, 0.56)
    paint_mat.metallic = 0.74
    paint_mat.roughness = 0.20
    paint_mat.rim_enabled = true
    paint_mat.rim = 0.22
    paint_mat.rim_tint = 0.40

    trim_mat = StandardMaterial3D.new()
    trim_mat.albedo_color = Color(0.07, 0.075, 0.085)
    trim_mat.roughness = 0.78

    chrome_mat = StandardMaterial3D.new()
    chrome_mat.albedo_color = Color(0.84, 0.87, 0.90)
    chrome_mat.metallic = 0.95
    chrome_mat.roughness = 0.12

    glass_mat = StandardMaterial3D.new()
    glass_mat.albedo_color = Color(0.06, 0.09, 0.13, 0.84)
    glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass_mat.metallic = 0.35
    glass_mat.roughness = 0.07

    lens_mat = StandardMaterial3D.new()
    lens_mat.albedo_color = Color(0.95, 0.97, 1.0)
    lens_mat.emission_enabled = true
    lens_mat.emission = Color(0.92, 0.96, 1.0)
    lens_mat.emission_energy_multiplier = 1.6

    brake_mat = StandardMaterial3D.new()
    brake_mat.albedo_color = Color(0.65, 0.04, 0.04)
    brake_mat.emission_enabled = true
    brake_mat.emission = Color(1.0, 0.08, 0.06)
    brake_mat.emission_energy_multiplier = 0.45

    rev_mat = StandardMaterial3D.new()
    rev_mat.albedo_color = Color(0.85, 0.88, 0.92)
    rev_mat.emission_enabled = true
    rev_mat.emission = Color(1.0, 1.0, 1.0)
    rev_mat.emission_energy_multiplier = 0.0

    ind_l_mat = StandardMaterial3D.new()
    ind_l_mat.albedo_color = Color(0.55, 0.32, 0.02)
    ind_l_mat.emission_enabled = true
    ind_l_mat.emission = Color(1.0, 0.52, 0.0)
    ind_l_mat.emission_energy_multiplier = 0.0
    ind_r_mat = ind_l_mat.duplicate()

func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = mat
    mi.position = pos
    mi.rotation_degrees = rot
    parent.add_child(mi)
    return mi

func _box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var bm := BoxMesh.new()
    bm.size = sz
    return _part(parent, bm, pos, mat, rot)

func _cyl(parent: Node3D, r1: float, r2: float, h: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var cm := CylinderMesh.new()
    cm.top_radius = r1
    cm.bottom_radius = r2
    cm.height = h
    return _part(parent, cm, pos, mat, rot)

func build_sedan(car: Node3D) -> Dictionary:
    var root := Node3D.new()
    root.name = "BodyRoot"
    car.add_child(root)
    # Lower chassis, sculpted fenders, doors, side skirts & bumpers
    _box(root, Vector3(1.86, 0.38, 4.34), Vector3(0, 0.42, 0.0), paint_mat)
    _box(root, Vector3(1.90, 0.16, 4.46), Vector3(0, 0.25, 0.0), trim_mat)
    _box(root, Vector3(1.94, 0.08, 2.30), Vector3(0, 0.19, 0.0), trim_mat)
    # Sculpted Front Hood + Dual Crease Ridges + Bumper + Grille
    _box(root, Vector3(1.72, 0.14, 1.58), Vector3(0, 0.65, 1.38), paint_mat, Vector3(5.5, 0, 0))
    _box(root, Vector3(0.08, 0.05, 1.44), Vector3(0.46, 0.72, 1.38), paint_mat, Vector3(5.5, 0, 0))
    _box(root, Vector3(0.08, 0.05, 1.44), Vector3(-0.46, 0.72, 1.38), paint_mat, Vector3(5.5, 0, 0))
    _box(root, Vector3(1.82, 0.24, 0.34), Vector3(0, 0.40, 2.18), paint_mat, Vector3(10, 0, 0))
    _box(root, Vector3(1.16, 0.18, 0.10), Vector3(0, 0.38, 2.32), trim_mat)
    _box(root, Vector3(1.10, 0.03, 0.12), Vector3(0, 0.42, 2.33), chrome_mat)
    # Wheel Arch Flares (Front & Rear)
    for zp in [1.38, -1.36]:
        for xp in [0.91, -0.91]:
            _box(root, Vector3(0.16, 0.14, 0.92), Vector3(xp, 0.60, zp), paint_mat)
            _box(root, Vector3(0.12, 0.38, 0.86), Vector3(xp * 0.93, 0.40, zp), trim_mat)
    # Trunk Deck, Lip Spoiler, Rear Diffuser, Dual Chrome Exhausts & Plates
    _box(root, Vector3(1.74, 0.18, 0.95), Vector3(0, 0.68, -1.68), paint_mat, Vector3(-4, 0, 0))
    _box(root, Vector3(1.66, 0.05, 0.18), Vector3(0, 0.81, -2.10), trim_mat, Vector3(8, 0, 0))
    _box(root, Vector3(1.50, 0.14, 0.20), Vector3(0, 0.22, -2.20), trim_mat)
    _cyl(root, 0.055, 0.055, 0.18, Vector3(0.54, 0.20, -2.26), chrome_mat, Vector3(90, 0, 0))
    _cyl(root, 0.055, 0.055, 0.18, Vector3(-0.54, 0.20, -2.26), chrome_mat, Vector3(90, 0, 0))
    var plate_m := StandardMaterial3D.new()
    plate_m.albedo_color = Color(0.92, 0.92, 0.90)
    _box(root, Vector3(0.46, 0.12, 0.04), Vector3(0, 0.27, 2.34), plate_m)
    _box(root, Vector3(0.46, 0.12, 0.04), Vector3(0, 0.44, -2.26), plate_m)
    # Roofline, Pillars, Side Mirrors, Door Handles & Glass
    _box(root, Vector3(1.42, 0.07, 1.38), Vector3(0, 1.15, -0.32), paint_mat)
    _box(root, Vector3(1.46, 0.04, 0.85), Vector3(0, 0.90, 0.56), glass_mat, Vector3(34, 0, 0))
    _box(root, Vector3(1.42, 0.04, 0.92), Vector3(0, 0.92, -1.24), glass_mat, Vector3(-28, 0, 0))
    for sx in [0.73, -0.73]:
        _box(root, Vector3(0.08, 0.07, 0.90), Vector3(sx, 0.91, 0.56), trim_mat, Vector3(34, 0, 0))
        _box(root, Vector3(0.08, 0.40, 0.12), Vector3(sx, 0.93, -0.32), trim_mat)
        _box(root, Vector3(0.09, 0.07, 0.94), Vector3(sx, 0.92, -1.24), trim_mat, Vector3(-28, 0, 0))
        _box(root, Vector3(0.04, 0.28, 1.30), Vector3(sx * 0.98, 0.92, -0.32), glass_mat)
        _box(root, Vector3(0.22, 0.10, 0.14), Vector3(sx * 1.40, 0.72, 0.46), paint_mat)
        _box(root, Vector3(0.04, 0.04, 0.20), Vector3(sx * 1.29, 0.52, 0.08), chrome_mat)
        _box(root, Vector3(0.04, 0.04, 0.20), Vector3(sx * 1.29, 0.53, -0.72), chrome_mat)
    return _build_lights_and_cockpit(car, root)
func _build_lights_and_cockpit(car: Node3D, root: Node3D) -> Dictionary:
    for sx in [0.64, -0.64]:
        _box(root, Vector3(0.36, 0.10, 0.10), Vector3(sx, 0.52, 2.22), lens_mat)
        _box(root, Vector3(0.40, 0.09, 0.08), Vector3(sx, 0.56, -2.23), brake_mat)
        _box(root, Vector3(0.16, 0.05, 0.08), Vector3(sx * 0.75, 0.50, -2.23), rev_mat)
    for zp in [2.20, -2.21]:
        _box(root, Vector3(0.12, 0.08, 0.08), Vector3(0.84, 0.50, zp), ind_l_mat)
        _box(root, Vector3(0.12, 0.08, 0.08), Vector3(-0.84, 0.50, zp), ind_r_mat)
    var hl := SpotLight3D.new()
    hl.position = Vector3(0.60, 0.54, 2.28)
    hl.rotation_degrees = Vector3(-4, 180, 0)
    hl.spot_range = 42.0
    hl.spot_angle = 30.0
    hl.light_energy = 0.0
    root.add_child(hl)
    var hr: SpotLight3D = hl.duplicate()
    hr.position.x = -0.60
    root.add_child(hr)

    # Soft Ground Contact Shadow under chassis
    var sh_img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
    for y in 64:
        for x in 64:
            var d := Vector2((x - 31.5) / 28.0, (y - 31.5) / 30.0).length()
            var a := clampf(1.0 - smoothstep(0.35, 1.0, d), 0.0, 1.0) * 0.62
            sh_img.set_pixel(x, y, Color(0.0, 0.0, 0.0, a))
    var sh_m := StandardMaterial3D.new()
    sh_m.albedo_texture = ImageTexture.create_from_image(sh_img)
    sh_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    sh_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var pm := PlaneMesh.new()
    pm.size = Vector2(2.35, 4.9)
    _part(root, pm, Vector3(0, 0.06, 0), sh_m)

    # Detailed Cockpit Interior (Dashboard Cowl, Console, Gauges, Multi-Spoke Wheel, Mirror)
    var cab := Node3D.new()
    root.add_child(cab)
    _box(cab, Vector3(1.38, 0.24, 0.56), Vector3(0, 0.72, 0.54), pbr.dash_leather)
    _box(cab, Vector3(0.50, 0.12, 0.42), Vector3(0.34, 0.85, 0.50), pbr.dash_leather)
    _box(cab, Vector3(0.28, 0.18, 1.10), Vector3(0, 0.54, 0.08), pbr.dash_leather)
    _box(cab, Vector3(0.22, 0.14, 0.06), Vector3(0, 0.76, 0.40), trim_mat, Vector3(-16, 0, 0))
    var scr_m := StandardMaterial3D.new()
    scr_m.albedo_color = Color(0.05, 0.14, 0.22)
    scr_m.emission_enabled = true
    scr_m.emission = Color(0.14, 0.46, 0.75)
    scr_m.emission_energy_multiplier = 0.75
    _box(cab, Vector3(0.20, 0.11, 0.02), Vector3(0, 0.76, 0.37), scr_m, Vector3(-16, 0, 0))
    # Rear-view mirror & gauge rings
    _box(cab, Vector3(0.22, 0.05, 0.04), Vector3(0, 1.04, 0.34), trim_mat)
    _box(cab, Vector3(0.36, 0.12, 0.03), Vector3(0.34, 0.81, 0.42), trim_mat)
    var dial_m := StandardMaterial3D.new()
    dial_m.albedo_color = Color(0.1, 0.5, 0.8)
    dial_m.emission_enabled = true
    dial_m.emission = Color(0.25, 0.75, 1.0)
    dial_m.emission_energy_multiplier = 1.2
    for dx in [0.25, 0.43]:
        var tm := TorusMesh.new()
        tm.inner_radius = 0.036
        tm.outer_radius = 0.045
        _part(cab, tm, Vector3(dx, 0.81, 0.40), dial_m, Vector3(90, 0, 0))
    var dash_lbl := Label3D.new()
    dash_lbl.text = "000\nN"
    dash_lbl.font_size = 28
    dash_lbl.pixel_size = 0.0022
    dash_lbl.modulate = Color(0.45, 0.90, 1.0)
    dash_lbl.position = Vector3(0.34, 0.81, 0.39)
    dash_lbl.rotation_degrees = Vector3(0, 180, 0)
    cab.add_child(dash_lbl)

    # Steering Column + Multi-Spoke Steering Wheel with Red Center Stripe
    _cyl(cab, 0.035, 0.045, 0.28, Vector3(0.34, 0.75, 0.34), trim_mat, Vector3(72, 0, 0))
    var sw := Node3D.new()
    sw.position = Vector3(0.34, 0.79, 0.22)
    sw.rotation_degrees = Vector3(-18, 0, 0)
    cab.add_child(sw)
    var rim := TorusMesh.new()
    rim.inner_radius = 0.135
    rim.outer_radius = 0.165
    _part(sw, rim, Vector3.ZERO, pbr.dash_leather, Vector3(90, 0, 0))
    _cyl(sw, 0.055, 0.055, 0.04, Vector3.ZERO, trim_mat, Vector3(90, 0, 0))
    _box(sw, Vector3(0.27, 0.032, 0.02), Vector3.ZERO, chrome_mat)
    _box(sw, Vector3(0.035, 0.14, 0.02), Vector3(0, -0.07, 0), chrome_mat)
    _box(sw, Vector3(0.025, 0.032, 0.035), Vector3(0, 0.15, 0), brake_mat)

    return {
        "body_root": root, "steer_wheel": sw, "dash_lbl": dash_lbl,
        "head_l": hl, "head_r": hr, "brake_mat": brake_mat,
        "rev_mat": rev_mat, "ind_l_mat": ind_l_mat, "ind_r_mat": ind_r_mat,
    }

func attach_wheel_visual(w: Node3D) -> void:
    _cyl(w, 0.36, 0.36, 0.24, Vector3.ZERO, pbr.tire_rubber, Vector3(0, 0, 90))
    _cyl(w, 0.24, 0.24, 0.25, Vector3.ZERO, trim_mat, Vector3(0, 0, 90))
    _cyl(w, 0.16, 0.16, 0.255, Vector3.ZERO, chrome_mat, Vector3(0, 0, 90))
    _cyl(w, 0.06, 0.06, 0.27, Vector3.ZERO, trim_mat, Vector3(0, 0, 90))
    for i in 5:
        var ang := deg_to_rad(i * 72.0)
        _box(w, Vector3(0.26, 0.04, 0.18), Vector3(0, cos(ang) * 0.11, sin(ang) * 0.11), chrome_mat, Vector3(i * 72.0, 0, 0))
    _box(w, Vector3(0.06, 0.09, 0.08), Vector3(0.06, 0.11, -0.10), brake_mat)
