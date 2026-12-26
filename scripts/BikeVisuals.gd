extends RefCounted

const MeshBuilderClass = preload("res://scripts/MeshBuilder.gd")
const AssetLoaderClass = preload("res://scripts/AssetLoader.gd")
const BP = preload("res://scripts/BikeParts.gd")

var paint_mat: StandardMaterial3D; var trim_mat: StandardMaterial3D; var brake_mat: StandardMaterial3D
var ind_l_mat: StandardMaterial3D; var ind_r_mat: StandardMaterial3D; var pbr
var chrome_m: StandardMaterial3D; var carbon_m: StandardMaterial3D; var disc_m: StandardMaterial3D
var plate_m: StandardMaterial3D; var seat_dark: StandardMaterial3D; var seat_tan: StandardMaterial3D
var gold_fork: StandardMaterial3D; var head_emit: StandardMaterial3D; var drl_emit: StandardMaterial3D
var glass_m: StandardMaterial3D; var cur_model: String = "superbike"

func _init(pbr_ref) -> void:
    pbr = pbr_ref
    paint_mat = StandardMaterial3D.new(); paint_mat.albedo_color = Color(0.84, 0.08, 0.12)
    paint_mat.metallic = 0.85; paint_mat.roughness = 0.14
    paint_mat.clearcoat_enabled = true; paint_mat.clearcoat_roughness = 0.05
    trim_mat = BP.std(Color(0.07, 0.075, 0.09), 0.2, 0.72)
    chrome_m = BP.std(Color(0.86, 0.88, 0.91), 0.96, 0.12)
    carbon_m = BP.std(Color(0.11, 0.12, 0.14), 0.35, 0.42)
    gold_fork = BP.std(Color(0.82, 0.65, 0.22), 0.88, 0.22)
    disc_m = BP.disc_mat(); plate_m = BP.plate_mat()
    seat_dark = BP.seat_mat(false); seat_tan = BP.seat_mat(true)
    brake_mat = BP.emit_mat(Color(0.68, 0.04, 0.04), Color(1.0, 0.08, 0.06), 0.5)
    ind_l_mat = BP.emit_mat(Color(0.55, 0.32, 0.02), Color(1.0, 0.52, 0.0), 0.0)
    ind_r_mat = ind_l_mat.duplicate()
    head_emit = BP.emit_mat(Color(0.96, 0.98, 1.0), Color(0.94, 0.97, 1.0), 2.1)
    drl_emit = BP.emit_mat(Color(0.90, 0.96, 1.0), Color(0.85, 0.95, 1.0), 2.6)
    glass_m = BP.glass_mat(Color(0.75, 0.85, 0.95), 0.34)

func build_bike(bike: Node3D, model_key: String = "superbike") -> Dictionary:
    cur_model = model_key
    var body_root := Node3D.new(); bike.add_child(body_root)
    var glb := AssetLoaderClass.instantiate_model("bikes", model_key, 150.0, false)
    var ex_pos := Vector3(-0.22, 0.52, -0.84)
    if glb != null:
        body_root.add_child(glb)
    else:
        _build_tank(body_root, model_key)
        _build_chassis(body_root, model_key)
        ex_pos = _build_exhaust(body_root, model_key)
        _build_rear(body_root, model_key)
    var fe: Dictionary = _build_front_end(body_root, model_key)
    return _build_rider_and_ao(bike, body_root, fe, ex_pos, model_key)

func _build_tank(root: Node3D, st: String) -> void:
    var prof: Array = []
    if st == "commuter":
        prof = [[0.58, 0.78, 0.16], [0.46, 0.89, 0.19], [0.28, 0.91, 0.19], [0.10, 0.84, 0.15], [-0.06, 0.75, 0.13]]
    elif st == "caferacer":
        prof = [[0.56, 0.77, 0.17], [0.42, 0.90, 0.21], [0.24, 0.91, 0.20], [0.06, 0.82, 0.14], [-0.08, 0.75, 0.12]]
    elif st == "naked":
        prof = [[0.62, 0.78, 0.20], [0.46, 0.92, 0.25], [0.28, 0.95, 0.23], [0.10, 0.86, 0.16], [-0.08, 0.75, 0.13]]
    else:
        prof = [[0.66, 0.76, 0.22], [0.50, 0.92, 0.25], [0.30, 0.97, 0.24], [0.10, 0.89, 0.18], [-0.10, 0.76, 0.14]]
    var rows: Array = []
    for p_raw in prof:
        var p: Array = p_raw
        var z: float = float(p[0]); var y: float = float(p[1]); var w: float = float(p[2])
        rows.append(MeshBuilderClass.catmull_row([Vector3(w, y - 0.15, z), Vector3(w * 0.56, y, z), Vector3(0.0, y + 0.032, z), Vector3(-w * 0.56, y, z), Vector3(-w, y - 0.15, z)], 2))
    BP.part(root, MeshBuilderClass.loft_grid(rows, false), Vector3.ZERO, paint_mat)
    BP.cyl(root, 0.042, 0.042, 0.018, Vector3(0, 0.95 if st != "commuter" else 0.935, 0.34), chrome_m, Vector3.ZERO, false, 10)
    BP.box(root, Vector3(0.08, 0.012, 0.16), Vector3(0, 0.87, 0.08), carbon_m, Vector3(-34, 0, 0), true)
    if st == "caferacer":
        BP.box(root, Vector3(0.04, 0.012, 0.44), Vector3(0, 0.935, 0.26), chrome_m, Vector3(-6, 0, 0), true)
        for sx in [0.19, -0.19]: BP.box(root, Vector3(0.02, 0.08, 0.20), Vector3(sx, 0.80, 0.20), trim_mat, Vector3(0, sx * 22.0, 0), true)
    elif st == "naked":
        for sx in [0.22, -0.22]: BP.box(root, Vector3(0.04, 0.22, 0.34), Vector3(sx, 0.78, 0.48), paint_mat, Vector3(-16, sx * -20.0, 0))
    elif st == "commuter":
        for sx in [0.192, -0.192]: BP.box(root, Vector3(0.012, 0.024, 0.32), Vector3(sx, 0.82, 0.30), chrome_m, Vector3(-4, 0, 0), true)

func _build_chassis(root: Node3D, st: String) -> void:
    BP.cap(root, 0.026, 0.56, Vector3(0, 0.58, 0.38), trim_mat, Vector3(36, 0, 0))
    for sx in [0.125, -0.125]:
        BP.box(root, Vector3(0.038, 0.068, 0.64), Vector3(sx, 0.37, -0.48), trim_mat if st == "commuter" else pbr.brushed_alum, Vector3(5.5, 0, 0))
        BP.cyl(root, 0.013, 0.013, 0.10, Vector3(sx * 1.65, 0.32, -0.12), trim_mat, Vector3(0, 0, 90))
        BP.cyl(root, 0.011, 0.011, 0.08, Vector3(sx * 1.65, 0.42, -0.58), pbr.brushed_alum, Vector3(0, 0, 90))
    BP.box(root, Vector3(0.035, 0.085, 0.58), Vector3(0.115, 0.40, -0.47), trim_mat, Vector3(5.0, 0, 0))
    BP.add_engine(root, trim_mat, pbr.brushed_alum, chrome_m, 6 if st != "superbike" else 3, st == "caferacer", Vector3(0, 0.44, 0.08))
    BP.add_shocks(root, chrome_m, trim_mat, brake_mat, st in ["commuter", "caferacer"])
    if st in ["commuter", "caferacer"]:
        var gm: Material = chrome_m if st == "caferacer" else trim_mat
        BP.cyl(root, 0.014, 0.014, 0.52, Vector3(0, 0.48, 0.32), gm, Vector3(0, 0, 90))
        for sx in [0.25, -0.25]:
            BP.cyl(root, 0.014, 0.014, 0.24, Vector3(sx, 0.40, 0.32), gm, Vector3(0, 0, 12 if sx > 0 else -12))
            BP.cyl(root, 0.014, 0.014, 0.16, Vector3(sx * 0.72, 0.30, 0.25), gm, Vector3(90, 0, 0))
    if st == "commuter":
        # Authentic Indian Saree Guard on left (+X) side over rear wheel
        BP.box(root, Vector3(0.016, 0.016, 0.44), Vector3(0.165, 0.64, -0.68), trim_mat)
        BP.box(root, Vector3(0.016, 0.016, 0.40), Vector3(0.165, 0.44, -0.70), trim_mat)
        for z_g in [-0.50, -0.62, -0.74, -0.86]:
            BP.cyl(root, 0.008, 0.008, 0.24, Vector3(0.165, 0.54, z_g), trim_mat, Vector3.ZERO, true, 6)
        BP.box(root, Vector3(0.09, 0.014, 0.22), Vector3(0.20, 0.42, -0.68), trim_mat)
    if st == "superbike":
        for sx in [0.21, -0.21]:
            BP.box(root, Vector3(0.04, 0.42, 0.74), Vector3(sx, 0.58, 0.28), paint_mat, Vector3(-8, 0, sx * -16.0))
            BP.box(root, Vector3(0.046, 0.09, 0.26), Vector3(sx * 1.08, 0.62, 0.28), carbon_m, Vector3(-12, 0, 0), true)
            BP.box(root, Vector3(0.09, 0.014, 0.16), Vector3(sx * 1.18, 0.72, 0.58), carbon_m, Vector3(-8, 0, sx * -12.0), true)
        BP.box(root, Vector3(0.32, 0.12, 0.62), Vector3(0, 0.25, 0.06), carbon_m)
    elif st == "naked":
        BP.box(root, Vector3(0.24, 0.10, 0.36), Vector3(0, 0.26, 0.18), carbon_m, Vector3(12, 0, 0))

func _build_exhaust(root: Node3D, st: String) -> Vector3:
    if st == "commuter":
        BP.cyl(root, 0.024, 0.024, 0.52, Vector3(-0.18, 0.32, -0.02), chrome_m, Vector3(84, 0, 0))
        BP.cyl(root, 0.052, 0.044, 0.72, Vector3(-0.19, 0.34, -0.62), trim_mat, Vector3(88, 0, 0))
        BP.box(root, Vector3(0.016, 0.072, 0.48), Vector3(-0.245, 0.35, -0.58), chrome_m, Vector3(-2, 0, 0), true)
        return Vector3(-0.19, 0.35, -1.00)
    if st == "caferacer":
        for sx in [0.195, -0.195]:
            BP.cyl(root, 0.024, 0.024, 0.54, Vector3(sx, 0.32, -0.04), chrome_m, Vector3(85, 0, 0))
            BP.cyl(root, 0.048, 0.036, 0.68, Vector3(sx, 0.34, -0.62), chrome_m, Vector3(88, 0, 0))
        return Vector3(-0.195, 0.35, -0.98)
    if st == "naked":
        BP.cyl(root, 0.038, 0.050, 0.46, Vector3(-0.195, 0.39, -0.50), carbon_m, Vector3(68, 0, 0))
        BP.cyl(root, 0.040, 0.040, 0.08, Vector3(-0.195, 0.47, -0.71), chrome_m, Vector3(68, 0, 0))
        return Vector3(-0.195, 0.49, -0.76)
    BP.cyl(root, 0.046, 0.056, 0.58, Vector3(-0.215, 0.46, -0.56), carbon_m, Vector3(66, 0, 0))
    BP.cyl(root, 0.048, 0.048, 0.08, Vector3(-0.215, 0.57, -0.82), pbr.brushed_alum, Vector3(66, 0, 0))
    return Vector3(-0.215, 0.59, -0.87)

func _build_rear(root: Node3D, st: String) -> void:
    var sm: Material = seat_tan if st == "caferacer" else seat_dark
    if st == "commuter":
        BP.cap(root, 0.115, 0.68, Vector3(0, 0.72, -0.44), sm, Vector3(88, 0, 0))
        BP.box(root, Vector3(0.24, 0.08, 0.34), Vector3(0, 0.68, -0.78), paint_mat, Vector3(-6, 0, 0))
        BP.cyl(root, 0.014, 0.014, 0.28, Vector3(0, 0.80, -0.94), chrome_m, Vector3(0, 0, 90))
        for sx in [0.135, -0.135]: BP.cyl(root, 0.014, 0.014, 0.22, Vector3(sx, 0.79, -0.84), chrome_m, Vector3(84, 0, 0))
        BP.box(root, Vector3(0.18, 0.18, 0.025), Vector3(0, 0.56, -1.04), trim_mat, Vector3(22, 0, 0))
        BP.box(root, Vector3(0.15, 0.075, 0.055), Vector3(0, 0.73, -0.98), brake_mat)
        BP.add_plate(root, Vector3(0, 0.62, -1.05), Vector3(16, 180, 0), "AD 01\nX 2026", plate_m, true)
    elif st == "caferacer":
        BP.cap(root, 0.115, 0.54, Vector3(0, 0.72, -0.36), sm, Vector3(89, 0, 0))
        BP.cap(root, 0.115, 0.22, Vector3(0, 0.74, -0.72), paint_mat, Vector3(72, 0, 0))
        BP.box(root, Vector3(0.17, 0.03, 0.26), Vector3(0, 0.68, -0.88), chrome_m, Vector3(12, 0, 0))
        BP.cyl(root, 0.038, 0.038, 0.06, Vector3(0, 0.74, -0.98), brake_mat, Vector3(90, 0, 0))
        BP.add_plate(root, Vector3(0, 0.63, -1.02), Vector3(18, 180, 0), "AD 01\nX 2026", plate_m, true, 0.9)
    else:
        BP.cap(root, 0.115, 0.38, Vector3(0, 0.73, -0.26), sm, Vector3(88, 0, 0))
        BP.cap(root, 0.10, 0.34, Vector3(0, 0.84, -0.68), sm, Vector3(70, 0, 0))
        BP.box(root, Vector3(0.20, 0.09, 0.44), Vector3(0, 0.82, -0.78), paint_mat, Vector3(-22, 0, 0))
        BP.box(root, Vector3(0.18, 0.045, 0.06), Vector3(0, 0.88, -1.00), brake_mat)
        BP.box(root, Vector3(0.05, 0.18, 0.025), Vector3(0, 0.72, -1.04), trim_mat, Vector3(26, 0, 0))
        BP.add_plate(root, Vector3(0, 0.70, -1.08), Vector3(24, 180, 0), "AD 01\nX 2026", plate_m, true, 0.88)
    for sx in [0.15, -0.15]:
        BP.box(root, Vector3(0.06, 0.014, 0.014), Vector3(sx * 0.8, 0.72, -1.01), trim_mat, Vector3.ZERO, true)
        BP.box(root, Vector3(0.06, 0.036, 0.036), Vector3(sx * 1.15, 0.72, -1.01), ind_l_mat if sx > 0 else ind_r_mat, Vector3.ZERO, true)
    BP.box(root, Vector3(0.05, 0.018, 0.012), Vector3(0, 0.50, -1.06), brake_mat, Vector3.ZERO, true)

func _build_front_end(body_root: Node3D, st: String) -> Dictionary:
    var fp := Node3D.new(); fp.position = Vector3(0, 0.80, 0.62); body_root.add_child(fp)
    var f_mat: Material = gold_fork if st in ["naked", "superbike"] else chrome_m
    for sx in [0.105, -0.105]:
        BP.cyl(fp, 0.024, 0.024, 0.56, Vector3(sx, -0.23, 0.08), f_mat, Vector3(-19.2, 0, 0))
        BP.cyl(fp, 0.030, 0.030, 0.24, Vector3(sx, -0.36, 0.125), trim_mat if st != "caferacer" else chrome_m, Vector3(-19.2, 0, 0))
        if st == "caferacer": BP.cyl(fp, 0.033, 0.033, 0.14, Vector3(sx, -0.16, 0.055), trim_mat, Vector3(-19.2, 0, 0), false, 8)
    BP.box(fp, Vector3(0.26, 0.03, 0.09), Vector3(0, 0.02, 0.0), trim_mat)
    BP.box(fp, Vector3(0.26, 0.03, 0.09), Vector3(0, -0.14, 0.055), trim_mat)
    var mg_rows: Array = []
    for i in 7:
        var a: float = deg_to_rad(lerpf(35.0, 145.0, float(i) / 6.0))
        var r_m: float = 0.365; var y: float = -0.46 + sin(a) * r_m; var z: float = 0.16 + cos(a) * r_m
        mg_rows.append([Vector3(0.072, y - 0.015, z), Vector3(0.035, y, z), Vector3(0, y + 0.008, z), Vector3(-0.035, y, z), Vector3(-0.072, y - 0.015, z)])
    BP.part(fp, MeshBuilderClass.loft_grid(mg_rows, false), Vector3.ZERO, paint_mat if st != "caferacer" else chrome_m)
    var sporty: bool = st in ["caferacer", "superbike"]
    var bar_y: float = 0.05 if sporty else 0.13
    BP.cyl(fp, 0.014, 0.014, 0.68, Vector3(0, bar_y, -0.02), trim_mat, Vector3(0, 0, 90))
    var grip_l := Node3D.new(); grip_l.position = Vector3(0.28 if sporty else 0.30, bar_y, -0.03); fp.add_child(grip_l)
    var grip_r := Node3D.new(); grip_r.position = Vector3(-(0.28 if sporty else 0.30), bar_y, -0.03); fp.add_child(grip_r)
    for sx in [1.0, -1.0]:
        BP.cyl(fp, 0.019, 0.019, 0.12, Vector3(sx * (0.28 if sporty else 0.30), bar_y, -0.03), pbr.perf_leather, Vector3(0, 0, 90), true)
        BP.box(fp, Vector3(0.11, 0.012, 0.014), Vector3(sx * 0.22, bar_y - 0.01, 0.04), chrome_m, Vector3(0, sx * -14.0, 0), true)
        if st != "superbike":
            BP.cyl(fp, 0.007, 0.007, 0.14, Vector3(sx * 0.28, bar_y + 0.07, -0.01), trim_mat, Vector3(0, 0, sx * -24.0), true, 6)
            BP.box(fp, Vector3(0.11, 0.068, 0.018), Vector3(sx * 0.33, bar_y + 0.14, 0.0), trim_mat, Vector3(0, sx * 18.0, 0), true)
        BP.box(fp, Vector3(0.055, 0.032, 0.032), Vector3(sx * 0.19, -0.04, 0.16), ind_l_mat if sx > 0 else ind_r_mat, Vector3.ZERO, true)
    BP.box(fp, Vector3(0.18, 0.088, 0.028), Vector3(0, bar_y + 0.05, 0.08), trim_mat, Vector3(-28, 0, 0), true)
    var dash_lbl := Label3D.new(); dash_lbl.text = "000 | 1\nLEAN 0°"; dash_lbl.font_size = 24; dash_lbl.pixel_size = 0.0018
    dash_lbl.modulate = Color(0.32, 0.94, 1.0); dash_lbl.position = Vector3(0, bar_y + 0.055, 0.062); dash_lbl.rotation_degrees = Vector3(28, 180, 0); fp.add_child(dash_lbl)
    if st == "caferacer":
        BP.cyl(fp, 0.105, 0.095, 0.11, Vector3(0, -0.02, 0.18), chrome_m, Vector3(90, 0, 0))
        BP.cyl(fp, 0.086, 0.086, 0.02, Vector3(0, -0.02, 0.23), head_emit, Vector3(90, 0, 0))
        BP.cyl(fp, 0.098, 0.098, 0.014, Vector3(0, -0.02, 0.245), glass_m, Vector3(90, 0, 0), true)
    elif st == "commuter":
        BP.box(fp, Vector3(0.28, 0.22, 0.18), Vector3(0, 0.0, 0.18), paint_mat)
        BP.box(fp, Vector3(0.21, 0.13, 0.03), Vector3(0, -0.02, 0.27), head_emit)
        BP.box(fp, Vector3(0.22, 0.14, 0.016), Vector3(0, -0.02, 0.285), glass_m, Vector3.ZERO, true)
        BP.box(fp, Vector3(0.24, 0.16, 0.02), Vector3(0, 0.16, 0.19), carbon_m, Vector3(-28, 0, 0), true)
    elif st == "naked":
        BP.box(fp, Vector3(0.24, 0.20, 0.16), Vector3(0, -0.02, 0.19), trim_mat, Vector3(12, 0, 0))
        for sx in [0.068, -0.068]: BP.box(fp, Vector3(0.08, 0.026, 0.03), Vector3(sx, 0.02, 0.27), drl_emit, Vector3(0, 0, sx * -20.0))
        BP.cyl(fp, 0.042, 0.042, 0.04, Vector3(0, -0.05, 0.27), head_emit, Vector3(90, 0, 0))
    else:
        BP.cap(body_root, 0.18, 0.42, Vector3(0, 0.78, 0.66), paint_mat, Vector3(114, 0, 0))
        for sx in [0.08, -0.08]: BP.cyl(body_root, 0.036, 0.036, 0.04, Vector3(sx, 0.79, 0.90), head_emit, Vector3(90, 0, 0))
        BP.box(body_root, Vector3(0.32, 0.26, 0.025), Vector3(0, 1.03, 0.68), pbr.windshield_mat, Vector3(-38, 0, 0), true)
    if st != "superbike": BP.add_plate(fp, Vector3(0, -0.17, 0.24), Vector3.ZERO, "AD 01 X", plate_m, false, 0.78)
    var hl := SpotLight3D.new(); hl.position = Vector3(0, 0.80, 0.92); hl.rotation_degrees = Vector3(-4, 180, 0)
    hl.spot_range = 44.0; hl.spot_angle = 34.0; hl.light_energy = 0.0; hl.light_color = Color(1.0, 0.95, 0.84); body_root.add_child(hl)
    return {"fp": fp, "gl": grip_l, "gr": grip_r, "dash": dash_lbl, "hl": hl}

func _build_rider_and_ao(bike: Node3D, body_root: Node3D, fe: Dictionary, ex_pos: Vector3, st: String) -> Dictionary:
    var suit := BP.std(Color(0.11, 0.12, 0.15), 0.1, 0.72); var visor := BP.std(Color(0.03, 0.05, 0.09), 0.90, 0.06)
    var lean_x: float = 12.0 if st == "commuter" else (20.0 if st == "naked" else 32.0)
    var r_torso := Node3D.new(); r_torso.position = Vector3(0, 0.76, -0.28); body_root.add_child(r_torso)
    BP.part(r_torso, MeshBuilderClass.build_torso_mesh(0.20, 0.14, 0.44), Vector3.ZERO, suit, Vector3(lean_x, 0, 0))
    var helmet := Node3D.new(); helmet.position = Vector3(0, 0.48, 0.09 + lean_x * 0.005); r_torso.add_child(helmet)
    var hm := SphereMesh.new(); hm.radius = 0.132; hm.height = 0.27; hm.radial_segments = 14; hm.rings = 7
    BP.part(helmet, hm, Vector3.ZERO, paint_mat)
    BP.box(helmet, Vector3(0.16, 0.075, 0.11), Vector3(0, -0.065, 0.09), paint_mat, Vector3(12, 0, 0))
    BP.box(helmet, Vector3(0.19, 0.082, 0.05), Vector3(0, 0.015, 0.122), visor, Vector3(-6, 0, 0), true)
    BP.box(helmet, Vector3(0.12, 0.025, 0.08), Vector3(0, 0.06, -0.125), carbon_m, Vector3(18, 0, 0), true)
    var sh_l := Node3D.new(); sh_l.position = Vector3(0.18, 0.35, 0.07 + lean_x * 0.003); r_torso.add_child(sh_l)
    var sh_r := Node3D.new(); sh_r.position = Vector3(-0.18, 0.35, 0.07 + lean_x * 0.003); r_torso.add_child(sh_r)
    var uam: ArrayMesh = MeshBuilderClass.build_limb_mesh(0.050, 0.042, 0.28)
    var fam: ArrayMesh = MeshBuilderClass.build_limb_mesh(0.042, 0.030, 0.28)
    var ua_l := BP.part(body_root, uam, Vector3.ZERO, suit); var fa_l := BP.part(body_root, fam, Vector3.ZERO, suit)
    var ua_r := BP.part(body_root, uam, Vector3.ZERO, suit); var fa_r := BP.part(body_root, fam, Vector3.ZERO, suit)
    BP.cap(fe["gl"], 0.030, 0.07, Vector3.ZERO, trim_mat, Vector3(0, 0, 90), true)
    BP.cap(fe["gr"], 0.030, 0.07, Vector3.ZERO, trim_mat, Vector3(0, 0, 90), true)
    for sx in [1.0, -1.0]:
        BP.cap(r_torso, 0.068, 0.38, Vector3(sx * 0.175, -0.02, 0.11), suit, Vector3(68, sx * 18, 0))
        BP.cap(r_torso, 0.052, 0.38, Vector3(sx * 0.195, -0.24, 0.08), trim_mat, Vector3(-16, 0, 0))
        BP.box(r_torso, Vector3(0.08, 0.065, 0.17), Vector3(sx * 0.195, -0.44, 0.12), trim_mat, Vector3.ZERO, true)
    var sh_img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
    for y in 64:
        for x in 64: sh_img.set_pixel(x, y, Color(0, 0, 0, clampf(1.0 - smoothstep(0.28, 1.0, Vector2((x - 31.5) / 28.0, (y - 31.5) / 30.0).length()), 0.0, 1.0) * 0.72))
    var sh_m := StandardMaterial3D.new(); sh_m.albedo_texture = ImageTexture.create_from_image(sh_img)
    sh_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sh_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var w_aos: Array = []
    for i in 2: var wa := BP.part(bike, PlaneMesh.new(), Vector3.ZERO, sh_m, Vector3.ZERO, true); wa.scale = Vector3(0.22, 1.0, 0.42); wa.top_level = true; w_aos.append(wa)
    var ex_pt := CPUParticles3D.new(); ex_pt.position = ex_pos; ex_pt.amount = 10; ex_pt.lifetime = 0.55; ex_pt.local_coords = false
    var sm := SphereMesh.new(); sm.radius = 0.09; sm.height = 0.18; var pm := StandardMaterial3D.new()
    pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; pm.vertex_color_use_as_albedo = true
    sm.material = pm; ex_pt.mesh = sm; ex_pt.direction = Vector3(0, 0.25, -1); ex_pt.initial_velocity_min = 0.6; ex_pt.initial_velocity_max = 1.4
    var g := Gradient.new(); g.set_color(0, Color(0.85, 0.88, 0.92, 0.20)); g.set_color(1, Color(0.85, 0.88, 0.92, 0.0)); ex_pt.color_ramp = g; body_root.add_child(ex_pt)
    return {"body_root": body_root, "fork_pivot": fe["fp"], "dash_lbl": fe["dash"], "head_l": fe["hl"], "r_torso": r_torso, "helmet": helmet, "sh_l": sh_l, "sh_r": sh_r, "grip_l": fe["gl"], "grip_r": fe["gr"], "ua_l": ua_l, "fa_l": fa_l, "ua_r": ua_r, "fa_r": fa_r, "w_aos": w_aos, "ex_pt": ex_pt}

func attach_bike_wheel(w: Node3D, bike: Node3D, pos: Vector3) -> Node3D:
    var is_front: bool = pos.z > 0.0
    var tw: float = 0.105 if is_front else (0.125 if cur_model == "commuter" else (0.15 if cur_model == "caferacer" else 0.18))
    BP.part(w, MeshBuilderClass.build_tire_lathe(0.33, 0.20, tw), Vector3.ZERO, pbr.tire_rubber)
    BP.cyl(w, 0.21, 0.21, tw * 0.72, Vector3.ZERO, trim_mat, Vector3(0, 0, 90))
    if cur_model in ["superbike", "naked"]:
        var tm := TorusMesh.new(); tm.inner_radius = 0.202; tm.outer_radius = 0.214
        BP.part(w, tm, Vector3(tw * 0.37, 0, 0), brake_mat, Vector3(0, 0, 90), true)
        BP.part(w, tm, Vector3(-tw * 0.37, 0, 0), brake_mat, Vector3(0, 0, 90), true)
    var spk_n: int = 10 if cur_model == "caferacer" else 5
    var spk_m: Material = chrome_m if cur_model == "caferacer" else pbr.brushed_alum
    for i in spk_n:
        var ang: float = float(i) * (360.0 / float(spk_n))
        var a: float = deg_to_rad(ang)
        BP.box(w, Vector3(tw * 0.65, 0.014 if cur_model == "caferacer" else 0.022, 0.20), Vector3(0, cos(a) * 0.10, sin(a) * 0.10), spk_m, Vector3(ang, 0, 0))
    var dq := QuadMesh.new(); dq.size = Vector2(0.32 if is_front else 0.24, 0.32 if is_front else 0.24)
    BP.part(w, dq, Vector3(-tw * 0.44 - 0.01, 0, 0), disc_m, Vector3(0, 90, 0), true)
    if is_front and cur_model in ["superbike", "caferacer"]: BP.part(w, dq, Vector3(tw * 0.44 + 0.01, 0, 0), disc_m, Vector3(0, 90, 0), true)
    if not is_front: BP.cyl(w, 0.105, 0.105, 0.014, Vector3(tw * 0.48 + 0.01, 0, 0), trim_mat, Vector3(0, 0, 90), true, 12)
    var kn := Node3D.new(); kn.position = pos; bike.add_child(kn)
    BP.box(kn, Vector3(0.036, 0.068, 0.088), Vector3(-tw * 0.46 - 0.02, 0.06, -0.10), brake_mat if cur_model in ["superbike", "naked"] else gold_fork, Vector3(38, 0, 0), true)
    return kn
