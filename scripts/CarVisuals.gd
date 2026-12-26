extends RefCounted

const MeshBuilderClass = preload("res://scripts/MeshBuilder.gd")

class ClusterUI extends Control:
    var kmh: int = 0
    var rpm: float = 900.0
    var gear_str: String = "1"
    var ind_l: bool = false
    var ind_r: bool = false
    var lights: bool = false

    func _draw() -> void:
        draw_rect(Rect2(0, 0, 320, 128), Color(0.03, 0.05, 0.09, 1.0))
        var c1 := Vector2(76, 70); var c2 := Vector2(244, 70)
        draw_arc(c1, 46, deg_to_rad(135), deg_to_rad(405), 24, Color(0.14, 0.24, 0.35), 7.0)
        draw_arc(c2, 46, deg_to_rad(135), deg_to_rad(405), 24, Color(0.14, 0.24, 0.35), 7.0)
        var sp_a: float = lerpf(135.0, 405.0, clampf(float(kmh) / 220.0, 0.0, 1.0))
        var rp_n: float = clampf((rpm - 850.0) / 6350.0, 0.0, 1.0)
        var rp_a: float = lerpf(135.0, 405.0, rp_n)
        draw_arc(c1, 46, deg_to_rad(135), deg_to_rad(sp_a), 20, Color(0.25, 0.85, 1.0), 7.0)
        draw_arc(c2, 46, deg_to_rad(135), deg_to_rad(rp_a), 20, Color(1.0, 0.22, 0.16) if rp_n > 0.8 else Color(0.25, 0.85, 1.0), 7.0)
        var fnt: Font = ThemeDB.fallback_font
        draw_string(fnt, Vector2(48, 76), "%03d" % kmh, HORIZONTAL_ALIGNMENT_CENTER, 56, 22, Color.WHITE)
        draw_string(fnt, Vector2(48, 96), "KM/H", HORIZONTAL_ALIGNMENT_CENTER, 56, 11, Color(0.55, 0.8, 0.95))
        draw_string(fnt, Vector2(216, 76), gear_str, HORIZONTAL_ALIGNMENT_CENTER, 56, 24, Color(1.0, 0.85, 0.25))
        draw_string(fnt, Vector2(216, 96), "GEAR", HORIZONTAL_ALIGNMENT_CENTER, 56, 11, Color(0.55, 0.8, 0.95))
        draw_string(fnt, Vector2(132, 72), "%d" % int(rpm), HORIZONTAL_ALIGNMENT_CENTER, 56, 14, Color(0.75, 0.9, 1.0))
        if ind_l: draw_string(fnt, Vector2(126, 30), "<", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.2, 1.0, 0.35))
        if ind_r: draw_string(fnt, Vector2(182, 30), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.2, 1.0, 0.35))
        if lights: draw_circle(Vector2(160, 24), 5.0, Color(0.3, 0.75, 1.0))

var paint_mat: StandardMaterial3D
var trim_mat: StandardMaterial3D
var chrome_mat: StandardMaterial3D
var glass_mat: StandardMaterial3D
var perf_leather: StandardMaterial3D
var lens_mat: StandardMaterial3D
var brake_mat: StandardMaterial3D
var rev_mat: StandardMaterial3D
var ind_l_mat: StandardMaterial3D
var ind_r_mat: StandardMaterial3D
var seat_mat: StandardMaterial3D
var pbr

func _init(pbr_ref) -> void:
    pbr = pbr_ref
    paint_mat = StandardMaterial3D.new()
    paint_mat.albedo_color = Color(0.05, 0.24, 0.56)
    paint_mat.metallic = 0.88
    paint_mat.roughness = 0.14
    paint_mat.clearcoat_enabled = true
    paint_mat.clearcoat = 1.0
    paint_mat.clearcoat_roughness = 0.06
    paint_mat.rim_enabled = true; paint_mat.rim = 0.25; paint_mat.rim_tint = 0.35

    trim_mat = _std(Color(0.065, 0.07, 0.085), 0.15, 0.74)
    chrome_mat = _std(Color(0.86, 0.89, 0.92), 0.96, 0.11)
    seat_mat = _std(Color(0.16, 0.17, 0.20), 0.05, 0.80)
    perf_leather = _make_perf_leather()
    glass_mat = _make_glass_mat()
    lens_mat = _emit(Color(0.95, 0.98, 1.0), Color(0.92, 0.96, 1.0), 1.7)
    brake_mat = _emit(Color(0.65, 0.04, 0.04), Color(1.0, 0.08, 0.06), 0.50)
    rev_mat = _emit(Color(0.85, 0.88, 0.92), Color(1.0, 1.0, 1.0), 0.0)
    ind_l_mat = _emit(Color(0.55, 0.32, 0.02), Color(1.0, 0.54, 0.0), 0.0)
    ind_r_mat = ind_l_mat.duplicate()

func _std(col: Color, met: float, rough: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new(); m.albedo_color = col; m.metallic = met; m.roughness = rough; return m

func _emit(col: Color, ecol: Color, e: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new(); m.albedo_color = col; m.emission_enabled = true; m.emission = ecol; m.emission_energy_multiplier = e; return m

func _make_perf_leather() -> StandardMaterial3D:
    var im := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
    for y in 128:
        for x in 128:
            var dot: bool = (x % 8 == 2 and y % 8 == 2)
            im.set_pixel(x, y, Color(0.05, 0.05, 0.06, 1.0) if dot else Color(0.14, 0.15, 0.17, 1.0))
    im.generate_mipmaps()
    var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(im)
    m.roughness = 0.72; m.uv1_scale = Vector3(4, 4, 1); return m

func _make_glass_mat() -> StandardMaterial3D:
    var im := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
    var rng := RandomNumberGenerator.new(); rng.seed = 77
    im.fill(Color(0.56, 0.74, 0.88, 0.16))
    for i in 75: im.set_pixel(rng.randi() % 128, rng.randi() % 128, Color(0.95, 0.98, 1.0, 0.24))
    im.generate_mipmaps()
    var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(im)
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.metallic = 0.15; m.roughness = 0.04
    m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; return m
func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, no_sh: bool = false) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.mesh = mesh; mi.material_override = mat; mi.position = pos; mi.rotation_degrees = rot
    if no_sh: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(mi); return mi

func _box(p: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, no_sh: bool = false) -> MeshInstance3D:
    var bm := BoxMesh.new(); bm.size = sz; return _part(p, bm, pos, mat, rot, no_sh)

func _cyl(p: Node3D, r1: float, r2: float, h: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, no_sh: bool = false) -> MeshInstance3D:
    var cm := CylinderMesh.new(); cm.top_radius = r1; cm.bottom_radius = r2; cm.height = h
    return _part(p, cm, pos, mat, rot, no_sh)

func build_sedan(car: Node3D) -> Dictionary:
    var root := Node3D.new(); root.name = "BodyRoot"; car.add_child(root)
    _part(root, MeshBuilderClass.build_hood_mesh(), Vector3.ZERO, paint_mat)
    _part(root, MeshBuilderClass.build_roof_trunk_mesh(), Vector3.ZERO, paint_mat)
    _part(root, MeshBuilderClass.build_flank_mesh(1.0), Vector3.ZERO, paint_mat)
    _part(root, MeshBuilderClass.build_flank_mesh(-1.0), Vector3.ZERO, paint_mat)
    _box(root, Vector3(1.86, 0.14, 4.44), Vector3(0, 0.24, 0.0), trim_mat)
    _box(root, Vector3(1.64, 0.05, 0.18), Vector3(0, 0.93, -2.14), paint_mat, Vector3(14, 0, 0))
    _box(root, Vector3(1.22, 0.18, 0.10), Vector3(0, 0.34, 2.30), trim_mat)
    _box(root, Vector3(1.16, 0.03, 0.12), Vector3(0, 0.38, 2.31), chrome_mat)
    _box(root, Vector3(1.50, 0.14, 0.18), Vector3(0, 0.24, -2.24), trim_mat)
    _cyl(root, 0.055, 0.055, 0.18, Vector3(0.55, 0.21, -2.30), chrome_mat, Vector3(90, 0, 0))
    _cyl(root, 0.055, 0.055, 0.18, Vector3(-0.55, 0.21, -2.30), chrome_mat, Vector3(90, 0, 0))
    var pm_pl := _std(Color(0.92, 0.92, 0.90), 0.1, 0.5)
    _box(root, Vector3(0.46, 0.12, 0.04), Vector3(0, 0.24, 2.33), pm_pl)
    _box(root, Vector3(0.46, 0.12, 0.04), Vector3(0, 0.48, -2.27), pm_pl)
    _box(root, Vector3(0.08, 0.04, 0.18), Vector3(0, 1.38, -0.82), trim_mat, Vector3(-18, 0, 0))
    _box(root, Vector3(1.48, 0.02, 0.94), Vector3(0, 1.07, 0.68), glass_mat, Vector3(36, 0, 0), true)
    _box(root, Vector3(1.46, 0.02, 0.94), Vector3(0, 1.06, -1.30), glass_mat, Vector3(-30, 0, 0), true)
    for sx in [0.76, -0.76]:
        _box(root, Vector3(0.06, 0.06, 0.96), Vector3(sx, 1.07, 0.68), trim_mat, Vector3(36, 0, 0))
        _box(root, Vector3(0.07, 0.54, 0.10), Vector3(sx, 1.05, -0.30), trim_mat)
        _box(root, Vector3(0.07, 0.06, 0.96), Vector3(sx, 1.06, -1.30), trim_mat, Vector3(-30, 0, 0))
        _box(root, Vector3(0.02, 0.38, 1.34), Vector3(sx * 0.99, 1.05, -0.30), glass_mat, Vector3.ZERO, true)
        _box(root, Vector3(0.24, 0.10, 0.14), Vector3(sx * 1.24, 0.82, 0.56), paint_mat)
        _box(root, Vector3(0.04, 0.04, 0.20), Vector3(sx * 1.25, 0.58, 0.06), chrome_mat)
        _box(root, Vector3(0.04, 0.04, 0.20), Vector3(sx * 1.25, 0.58, -0.72), chrome_mat)
        _box(root, Vector3(0.06, 0.42, 1.50), Vector3(sx * 1.04, 0.58, -0.10), perf_leather, Vector3.ZERO, true)
        _box(root, Vector3(0.11, 0.07, 0.65), Vector3(sx * 0.96, 0.64, 0.02), trim_mat, Vector3.ZERO, true)
    _box(root, Vector3(0.56, 0.02, 0.03), Vector3(0.24, 0.84, 1.02), trim_mat, Vector3(0, -14, 0), true)
    _box(root, Vector3(0.56, 0.02, 0.03), Vector3(-0.32, 0.84, 1.02), trim_mat, Vector3(0, -14, 0), true)
    for sx in [0.64, -0.64]:
        _box(root, Vector3(0.36, 0.09, 0.10), Vector3(sx, 0.50, 2.26), lens_mat)
        _box(root, Vector3(0.42, 0.09, 0.08), Vector3(sx, 0.66, -2.23), brake_mat)
        _box(root, Vector3(0.16, 0.05, 0.08), Vector3(sx * 0.72, 0.58, -2.24), rev_mat)
    _box(root, Vector3(0.96, 0.03, 0.07), Vector3(0, 0.68, -2.23), brake_mat)
    for zp in [2.22, -2.22]:
        _box(root, Vector3(0.12, 0.07, 0.08), Vector3(0.84, 0.52, zp), ind_l_mat)
        _box(root, Vector3(0.12, 0.07, 0.08), Vector3(-0.84, 0.52, zp), ind_r_mat)
    var hl := SpotLight3D.new(); hl.position = Vector3(0.60, 0.52, 2.32); hl.rotation_degrees = Vector3(-4, 180, 0)
    hl.spot_range = 46.0; hl.spot_angle = 32.0; hl.light_energy = 0.0; hl.light_color = Color(1.0, 0.94, 0.82); root.add_child(hl)
    var hr: SpotLight3D = hl.duplicate(); hr.position.x = -0.60; root.add_child(hr)
    return _build_cockpit_and_driver(car, root, hl, hr)
func _build_cockpit_and_driver(car: Node3D, root: Node3D, hl: SpotLight3D, hr: SpotLight3D) -> Dictionary:
    var sh_img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
    for y in 64:
        for x in 64:
            var d := Vector2((x - 31.5) / 28.0, (y - 31.5) / 30.0).length()
            sh_img.set_pixel(x, y, Color(0, 0, 0, clampf(1.0 - smoothstep(0.30, 1.0, d), 0.0, 1.0) * 0.72))
    var sh_m := StandardMaterial3D.new(); sh_m.albedo_texture = ImageTexture.create_from_image(sh_img)
    sh_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sh_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var pm := PlaneMesh.new(); pm.size = Vector2(2.45, 5.0); _part(root, pm, Vector3(0, 0.06, 0), sh_m, Vector3.ZERO, true)
    for sx in [0.38, -0.38]:
        _box(root, Vector3(0.48, 0.14, 0.50), Vector3(sx, 0.44, -0.18), seat_mat, Vector3(-6, 0, 0), true)
        _box(root, Vector3(0.46, 0.58, 0.14), Vector3(sx, 0.72, -0.44), seat_mat, Vector3(-14, 0, 0), true)
        _box(root, Vector3(0.24, 0.20, 0.10), Vector3(sx, 1.06, -0.50), seat_mat, Vector3(-10, 0, 0), true)

    var cab := Node3D.new(); root.add_child(cab)
    _part(cab, MeshBuilderClass.build_dash_mesh(), Vector3.ZERO, perf_leather, Vector3.ZERO, true)
    _box(cab, Vector3(0.30, 0.22, 1.25), Vector3(0, 0.50, 0.20), perf_leather, Vector3.ZERO, true)
    var gps := _emit(Color(0.06, 0.18, 0.28), Color(0.18, 0.58, 0.85), 0.75)
    _box(cab, Vector3(0.24, 0.14, 0.03), Vector3(0, 0.88, 0.56), gps, Vector3(-14, 0, 0), true)

    # Live Digital Virtual Cockpit Cluster (SubViewport)
    var cvp := SubViewport.new(); cvp.size = Vector2i(320, 128); cvp.render_target_update_mode = SubViewport.UPDATE_DISABLED; cab.add_child(cvp)
    var cui := ClusterUI.new(); cui.size = Vector2(320, 128); cvp.add_child(cui)
    var cl_mat := StandardMaterial3D.new(); cl_mat.albedo_texture = cvp.get_texture()
    cl_mat.emission_enabled = true; cl_mat.emission_texture = cvp.get_texture(); cl_mat.emission_energy_multiplier = 1.4
    var qg := QuadMesh.new(); qg.size = Vector2(0.38, 0.13)
    _part(cab, qg, Vector3(0.38, 0.87, 0.562), cl_mat, Vector3(0, 180, 0), true)

    # Mounted Rearview Mirror w/ Stalk to Roof Header (Zero floating!)
    _cyl(cab, 0.012, 0.014, 0.11, Vector3(0, 1.25, 0.42), trim_mat, Vector3(12, 0, 0), true)
    _box(cab, Vector3(0.24, 0.062, 0.03), Vector3(0, 1.20, 0.42), trim_mat, Vector3.ZERO, true)
    var mvp := SubViewport.new(); mvp.size = Vector2i(160, 64); mvp.render_target_update_mode = SubViewport.UPDATE_DISABLED; cab.add_child(mvp)
    var mcam := Camera3D.new(); mcam.fov = 58.0; mcam.far = 260.0; mcam.current = true; mvp.add_child(mcam)
    var mir_mat := StandardMaterial3D.new(); mir_mat.albedo_texture = mvp.get_texture()
    mir_mat.uv1_scale = Vector3(-1, 1, 1); mir_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var qm := QuadMesh.new(); qm.size = Vector2(0.22, 0.052)
    _part(cab, qm, Vector3(0, 1.20, 0.402), mir_mat, Vector3(0, 180, 0), true)

    _cyl(cab, 0.036, 0.046, 0.30, Vector3(0.38, 0.80, 0.44), trim_mat, Vector3(72, 0, 0), true)
    var sw := Node3D.new(); sw.position = Vector3(0.38, 0.84, 0.32); sw.rotation_degrees = Vector3(-18, 0, 0); cab.add_child(sw)
    var rim := TorusMesh.new(); rim.inner_radius = 0.14; rim.outer_radius = 0.172
    _part(sw, rim, Vector3.ZERO, perf_leather, Vector3(90, 0, 0), true)
    _cyl(sw, 0.056, 0.056, 0.04, Vector3.ZERO, trim_mat, Vector3(90, 0, 0), true)
    _box(sw, Vector3(0.28, 0.032, 0.02), Vector3.ZERO, chrome_mat, Vector3.ZERO, true)
    _box(sw, Vector3(0.035, 0.14, 0.02), Vector3(0, -0.07, 0), chrome_mat, Vector3.ZERO, true)
    _box(sw, Vector3(0.026, 0.034, 0.038), Vector3(0, 0.155, 0), brake_mat, Vector3.ZERO, true)
    _box(cab, Vector3(0.14, 0.04, 0.18), Vector3(0.03, 0.62, 0.25), trim_mat, Vector3.ZERO, true)
    var gear_piv := Node3D.new(); gear_piv.position = Vector3(0.03, 0.63, 0.25); cab.add_child(gear_piv)
    _cyl(gear_piv, 0.014, 0.018, 0.18, Vector3(0, 0.09, 0), chrome_mat, Vector3.ZERO, true)
    _part(gear_piv, SphereMesh.new(), Vector3(0, 0.19, 0), perf_leather, Vector3.ZERO, true).scale = Vector3(0.032, 0.032, 0.032)
    var hb_piv := Node3D.new(); hb_piv.position = Vector3(-0.08, 0.62, 0.04); cab.add_child(hb_piv)
    _box(hb_piv, Vector3(0.035, 0.04, 0.20), Vector3(0, 0.02, 0.09), trim_mat, Vector3(-12, 0, 0), true)
    var ped_b := _box(cab, Vector3(0.08, 0.09, 0.02), Vector3(0.38, 0.44, 0.72), chrome_mat, Vector3(25, 0, 0), true)
    var ped_g := _box(cab, Vector3(0.055, 0.12, 0.02), Vector3(0.26, 0.43, 0.73), chrome_mat, Vector3(30, 0, 0), true)
    var jacket := _std(Color(0.15, 0.19, 0.27), 0.05, 0.88)
    var skin := _std(Color(0.76, 0.56, 0.44), 0.0, 0.70)
    _box(root, Vector3(0.36, 0.44, 0.20), Vector3(0.38, 0.76, -0.26), jacket, Vector3(-12, 0, 0), true)
    var head := Node3D.new(); head.position = Vector3(0.38, 1.09, -0.28); root.add_child(head)
    var hm := SphereMesh.new(); hm.radius = 0.11; _part(head, hm, Vector3.ZERO, skin, Vector3.ZERO, true)
    _box(sw, Vector3(0.05, 0.09, 0.05), Vector3(0.15, 0.02, -0.02), skin, Vector3.ZERO, true)
    _box(sw, Vector3(0.05, 0.09, 0.05), Vector3(-0.15, 0.02, -0.02), skin, Vector3.ZERO, true)
    var arm_l := _cyl(root, 0.044, 0.054, 0.42, Vector3(0.55, 0.84, 0.02), jacket, Vector3(72, 0, 10), true)
    var arm_r := _cyl(root, 0.044, 0.054, 0.42, Vector3(0.21, 0.84, 0.02), jacket, Vector3(72, 0, -10), true)
    return {
        "body_root": root, "steer_wheel": sw, "cluster_vp": cvp, "cluster_ui": cui,
        "gear_piv": gear_piv, "hb_piv": hb_piv, "ped_b": ped_b, "ped_g": ped_g,
        "driver_head": head, "arm_l": arm_l, "arm_r": arm_r, "mirror_vp": mvp, "mirror_cam": mcam,
        "head_l": hl, "head_r": hr, "brake_mat": brake_mat, "rev_mat": rev_mat, "ind_l_mat": ind_l_mat, "ind_r_mat": ind_r_mat,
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
