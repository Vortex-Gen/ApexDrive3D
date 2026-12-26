extends RefCounted

const MeshBuilderClass = preload("res://scripts/MeshBuilder.gd")
const AssetLoaderClass = preload("res://scripts/AssetLoader.gd")

class ClusterUI extends Control:
    var kmh: int = 0; var rpm: float = 900.0; var max_rpm: float = 7200.0; var gear_str: String = "1"
    var ind_l: bool = false; var ind_r: bool = false; var light_mode: int = 0; var abs_on: bool = false
    func _draw() -> void:
        draw_rect(Rect2(0, 0, 256, 128), Color(0.02, 0.04, 0.08, 1.0))
        var c1 := Vector2(62, 70); var c2 := Vector2(194, 70)
        draw_arc(c1, 40, deg_to_rad(135), deg_to_rad(405), 22, Color(0.14, 0.22, 0.34), 6.0)
        draw_arc(c2, 40, deg_to_rad(135), deg_to_rad(405), 22, Color(0.14, 0.22, 0.34), 6.0)
        var rp_n: float = clampf((rpm - 850.0) / maxf(1000.0, max_rpm - 850.0), 0.0, 1.0)
        draw_arc(c1, 40, deg_to_rad(135), deg_to_rad(lerpf(135.0, 405.0, clampf(float(kmh) / 220.0, 0.0, 1.0))), 18, Color(0.25, 0.85, 1.0), 6.0)
        draw_arc(c2, 40, deg_to_rad(135), deg_to_rad(lerpf(135.0, 405.0, rp_n)), 18, Color(1.0, 0.20, 0.14) if rp_n > 0.82 else Color(0.25, 0.85, 1.0), 6.0)
        var fnt: Font = ThemeDB.fallback_font
        draw_string(fnt, Vector2(34, 76), "%03d" % kmh, HORIZONTAL_ALIGNMENT_CENTER, 56, 20, Color.WHITE)
        draw_string(fnt, Vector2(34, 94), "KM/H", HORIZONTAL_ALIGNMENT_CENTER, 56, 10, Color(0.55, 0.8, 0.95))
        draw_string(fnt, Vector2(166, 76), gear_str, HORIZONTAL_ALIGNMENT_CENTER, 56, 22, Color(1.0, 0.85, 0.25))
        draw_string(fnt, Vector2(166, 94), "GEAR", HORIZONTAL_ALIGNMENT_CENTER, 56, 10, Color(0.55, 0.8, 0.95))
        if ind_l: draw_string(fnt, Vector2(102, 28), "<", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.2, 1.0, 0.35))
        if ind_r: draw_string(fnt, Vector2(146, 28), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.2, 1.0, 0.35))
        if light_mode > 0: draw_circle(Vector2(128, 22), 5.0, Color(0.25, 0.65, 1.0) if light_mode == 2 else Color(0.2, 0.95, 0.5))
        if abs_on: draw_string(fnt, Vector2(114, 114), "ABS", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.65, 0.1))

var trim_mat: StandardMaterial3D; var grille_mat: StandardMaterial3D; var mirror_glass_mat: StandardMaterial3D
var lens_mat: StandardMaterial3D; var drl_mat: StandardMaterial3D; var brake_mat: StandardMaterial3D
var rev_mat: StandardMaterial3D; var ind_l_mat: StandardMaterial3D; var ind_r_mat: StandardMaterial3D; var seat_mat: StandardMaterial3D; var pbr

func _init(pbr_ref) -> void:
    pbr = pbr_ref; trim_mat = _std(Color(0.065, 0.07, 0.085), 0.15, 0.74); seat_mat = _std(Color(0.15, 0.16, 0.19), 0.05, 0.78)
    mirror_glass_mat = _std(Color(0.65, 0.78, 0.88), 0.95, 0.05)
    var gim := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8); gim.fill(Color(0.04, 0.045, 0.055))
    for y in range(0, 64, 8):
        for x in range(0, 64, 8): gim.fill_rect(Rect2i(x + ((y / 8) % 2) * 4, y + 1, 5, 5), Color(0.14, 0.15, 0.18))
    gim.generate_mipmaps(); grille_mat = StandardMaterial3D.new(); grille_mat.albedo_texture = ImageTexture.create_from_image(gim); grille_mat.roughness = 0.65; grille_mat.uv1_scale = Vector3(5, 2, 1)
    lens_mat = _emit(Color(0.95, 0.98, 1.0), Color(0.92, 0.96, 1.0), 1.8); drl_mat = _emit(Color(0.92, 0.98, 1.0), Color(0.85, 0.95, 1.0), 2.4)
    brake_mat = _emit(Color(0.65, 0.04, 0.04), Color(1.0, 0.08, 0.06), 0.55); rev_mat = _emit(Color(0.85, 0.88, 0.92), Color(1.0, 1.0, 1.0), 0.0)
    ind_l_mat = _emit(Color(0.55, 0.32, 0.02), Color(1.0, 0.54, 0.0), 0.0); ind_r_mat = ind_l_mat.duplicate()

func _std(col: Color, met: float, rough: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new(); m.albedo_color = col; m.metallic = met; m.roughness = rough; return m
func _emit(col: Color, ecol: Color, e: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new(); m.albedo_color = col; m.emission_enabled = true; m.emission = ecol; m.emission_energy_multiplier = e; return m
func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, no_sh: bool = false) -> MeshInstance3D:
    var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat; mi.position = pos; mi.rotation_degrees = rot
    if no_sh: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(mi); return mi
func _box(p: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, no_sh: bool = false) -> MeshInstance3D:
    var bm := BoxMesh.new(); bm.size = sz; return _part(p, bm, pos, mat, rot, no_sh)
func _cyl(p: Node3D, r1: float, r2: float, h: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, no_sh: bool = false) -> MeshInstance3D:
    var cm := CylinderMesh.new(); cm.top_radius = r1; cm.bottom_radius = r2; cm.height = h; return _part(p, cm, pos, mat, rot, no_sh)
func _cap(p: Node3D, r: float, h: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, no_sh: bool = false) -> MeshInstance3D:
    var cm := CapsuleMesh.new(); cm.radius = r; cm.height = h; cm.radial_segments = 10; cm.rings = 3; return _part(p, cm, pos, mat, rot, no_sh)

func build_sedan(car: Node3D, model_key: String = "sedan") -> Dictionary:
    var root := Node3D.new(); root.name = "BodyRoot"; car.add_child(root)
    var glb_ext := AssetLoaderClass.instantiate_model("cars", model_key, 180.0, false)
    if glb_ext != null:
        _fit_glb(glb_ext); root.add_child(glb_ext)
    else:
        _part(root, MeshBuilderClass.build_hood_mesh(), Vector3.ZERO, pbr.car_paint)
        _part(root, MeshBuilderClass.build_roof_trunk_mesh(), Vector3.ZERO, pbr.car_paint)
        _part(root, MeshBuilderClass.build_flank_mesh(1.0), Vector3.ZERO, pbr.car_paint)
        _part(root, MeshBuilderClass.build_flank_mesh(-1.0), Vector3.ZERO, pbr.car_paint)
        for sx in [1.0, -1.0]:
            for zc in [1.38, -1.36]:
                _part(root, MeshBuilderClass.build_wheel_well(sx, zc), Vector3.ZERO, trim_mat)
                _part(root, MeshBuilderClass.build_fender_lip(sx, zc), Vector3.ZERO, pbr.car_paint)
        _box(root, Vector3(1.86, 0.14, 4.44), Vector3(0, 0.24, 0.0), trim_mat)
        _cap(root, 0.04, 1.56, Vector3(0, 0.94, -2.14), pbr.car_paint, Vector3(0, 0, 90)) # Rounded ducktail
        _box(root, Vector3(1.26, 0.22, 0.08), Vector3(0, 0.35, 2.31), grille_mat)
        _box(root, Vector3(1.30, 0.025, 0.10), Vector3(0, 0.46, 2.32), pbr.brushed_alum)
        _box(root, Vector3(1.30, 0.025, 0.10), Vector3(0, 0.24, 2.32), pbr.brushed_alum)
        _cyl(root, 0.055, 0.055, 0.03, Vector3(0, 0.36, 2.34), pbr.brushed_alum, Vector3(90, 0, 0)) # Emblem
        _box(root, Vector3(1.54, 0.14, 0.18), Vector3(0, 0.24, -2.24), trim_mat)
        for sx in [-0.46, -0.15, 0.15, 0.46]: _box(root, Vector3(0.035, 0.12, 0.22), Vector3(sx, 0.20, -2.28), trim_mat)
        for sx in [0.55, -0.55]: _cyl(root, 0.055, 0.055, 0.18, Vector3(sx, 0.21, -2.31), pbr.brushed_alum, Vector3(90, 0, 0))
        var pm_pl := _std(Color(0.92, 0.92, 0.90), 0.1, 0.5)
        _box(root, Vector3(0.46, 0.12, 0.04), Vector3(0, 0.24, 2.34), pm_pl); _box(root, Vector3(0.46, 0.12, 0.04), Vector3(0, 0.48, -2.27), pm_pl)
        _box(root, Vector3(1.48, 0.02, 0.94), Vector3(0, 1.07, 0.68), pbr.windshield_mat, Vector3(36, 0, 0), true)
        _box(root, Vector3(1.46, 0.02, 0.94), Vector3(0, 1.06, -1.30), pbr.windshield_mat, Vector3(-30, 0, 0), true)
        for sx in [0.76, -0.76]:
            _cap(root, 0.028, 0.88, Vector3(sx, 1.07, 0.68), trim_mat, Vector3(-54, 0, 0))
            _box(root, Vector3(0.07, 0.54, 0.10), Vector3(sx, 1.05, -0.30), trim_mat)
            _cap(root, 0.032, 0.88, Vector3(sx, 1.06, -1.30), trim_mat, Vector3(60, 0, 0))
            _box(root, Vector3(0.02, 0.38, 1.34), Vector3(sx * 0.99, 1.05, -0.30), pbr.windshield_mat, Vector3.ZERO, true)
            _cap(root, 0.045, 0.14, Vector3(sx * 1.08, 0.84, 0.56), pbr.car_paint, Vector3(0, 0, 90))
            _part(root, QuadMesh.new(), Vector3(sx * 1.08, 0.84, 0.50), mirror_glass_mat, Vector3(0, 180, 0), true).scale = Vector3(0.18, 0.07, 1.0)
            _box(root, Vector3(0.02, 0.02, 0.14), Vector3(sx * 1.12, 0.60, 0.06), pbr.brushed_alum)
            _box(root, Vector3(0.02, 0.02, 0.14), Vector3(sx * 1.12, 0.60, -0.72), pbr.brushed_alum)
    var res: Dictionary = _build_cockpit_and_ik(car, root)
    res["ext_glb"] = glb_ext
    return res
func _build_cockpit_and_ik(car: Node3D, root: Node3D) -> Dictionary:
    var wp_l := Node3D.new(); wp_l.position = Vector3(0.46, 0.86, 0.94); wp_l.rotation_degrees = Vector3(-54, 0, 0); root.add_child(wp_l)
    _box(wp_l, Vector3(0.56, 0.022, 0.025), Vector3(-0.26, 0, 0), trim_mat, Vector3.ZERO, true)
    var wp_r := Node3D.new(); wp_r.position = Vector3(-0.04, 0.86, 0.94); wp_r.rotation_degrees = Vector3(-54, 0, 0); root.add_child(wp_r)
    _box(wp_r, Vector3(0.56, 0.022, 0.025), Vector3(-0.26, 0, 0), trim_mat, Vector3.ZERO, true)
    for sx in [0.64, -0.64]:
        _box(root, Vector3(0.36, 0.08, 0.08), Vector3(sx, 0.49, 2.24), trim_mat)
        _cyl(root, 0.035, 0.035, 0.06, Vector3(sx - 0.08 * signf(sx), 0.50, 2.27), lens_mat, Vector3(90, 0, 0))
        _cyl(root, 0.032, 0.032, 0.06, Vector3(sx + 0.06 * signf(sx), 0.50, 2.27), lens_mat, Vector3(90, 0, 0))
        _box(root, Vector3(0.34, 0.022, 0.06), Vector3(sx, 0.46, 2.27), drl_mat)
        _box(root, Vector3(0.42, 0.09, 0.08), Vector3(sx, 0.66, -2.23), brake_mat)
        _box(root, Vector3(0.16, 0.05, 0.08), Vector3(sx * 0.72, 0.58, -2.24), rev_mat)
    _box(root, Vector3(0.96, 0.03, 0.07), Vector3(0, 0.68, -2.23), brake_mat)
    for zp in [2.22, -2.22]: _box(root, Vector3(0.12, 0.06, 0.08), Vector3(0.84, 0.52, zp), ind_l_mat); _box(root, Vector3(0.12, 0.06, 0.08), Vector3(-0.84, 0.52, zp), ind_r_mat)
    var hl := SpotLight3D.new(); hl.position = Vector3(0.60, 0.52, 2.32); hl.rotation_degrees = Vector3(-4, 180, 0)
    hl.spot_range = 48.0; hl.spot_angle = 32.0; hl.light_energy = 0.0; hl.light_color = Color(1.0, 0.94, 0.82); root.add_child(hl)
    var hr: SpotLight3D = hl.duplicate(); hr.position.x = -0.60; root.add_child(hr)

    var cab := Node3D.new(); root.add_child(cab)
    var seat_mesh: ArrayMesh = MeshBuilderClass.build_seat_mesh()
    for sx in [0.38, -0.38]:
        _part(cab, seat_mesh, Vector3(sx, 0.06, -0.18), seat_mat, Vector3.ZERO, true)
        _box(cab, Vector3(0.38, 0.025, 0.14), Vector3(sx, 1.27, 0.34), trim_mat, Vector3(14, 0, 0), true)
    for sx in [0.76, -0.76]: _box(cab, Vector3(0.06, 0.42, 1.50), Vector3(sx * 1.04, 0.58, -0.10), pbr.perf_leather, Vector3.ZERO, true)
    _part(cab, MeshBuilderClass.build_dash_mesh(), Vector3.ZERO, pbr.dash_leather, Vector3.ZERO, true)
    _box(cab, Vector3(1.48, 0.02, 0.04), Vector3(0, 0.80, 0.62), pbr.brushed_alum, Vector3.ZERO, true)
    _box(cab, Vector3(0.30, 0.22, 1.25), Vector3(0, 0.50, 0.20), pbr.dash_leather, Vector3.ZERO, true)
    _box(cab, Vector3(0.24, 0.14, 0.03), Vector3(0, 0.88, 0.56), _emit(Color(0.06, 0.18, 0.28), Color(0.18, 0.58, 0.85), 0.85), Vector3(-14, 0, 0), true)
    var cvp := SubViewport.new(); cvp.size = Vector2i(256, 128); cvp.render_target_update_mode = SubViewport.UPDATE_DISABLED; cab.add_child(cvp)
    var cui := ClusterUI.new(); cui.size = Vector2(256, 128); cvp.add_child(cui)
    var cl_mat := StandardMaterial3D.new(); cl_mat.albedo_texture = cvp.get_texture(); cl_mat.emission_enabled = true; cl_mat.emission_texture = cvp.get_texture(); cl_mat.emission_energy_multiplier = 1.45
    var qg := QuadMesh.new(); qg.size = Vector2(0.38, 0.13); _part(cab, qg, Vector3(0.38, 0.87, 0.562), cl_mat, Vector3(0, 180, 0), true)

    _box(cab, Vector3(0.04, 0.10, 0.03), Vector3(0, 1.27, 0.43), trim_mat, Vector3(14, 0, 0), true)
    _box(cab, Vector3(0.26, 0.072, 0.032), Vector3(0, 1.20, 0.42), trim_mat, Vector3.ZERO, true)
    var mvp := SubViewport.new(); mvp.size = Vector2i(256, 128); mvp.render_target_update_mode = SubViewport.UPDATE_DISABLED; cab.add_child(mvp)
    var mcam := Camera3D.new(); mcam.fov = 58.0; mcam.far = 260.0; mcam.current = true; mvp.add_child(mcam)
    var mir_mat := StandardMaterial3D.new(); mir_mat.albedo_texture = mvp.get_texture(); mir_mat.uv1_scale = Vector3(-1, 1, 1); mir_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var qm := QuadMesh.new(); qm.size = Vector2(0.23, 0.056); _part(cab, qm, Vector3(0, 1.20, 0.402), mir_mat, Vector3(0, 180, 0), true)

    _cyl(cab, 0.036, 0.046, 0.30, Vector3(0.38, 0.80, 0.44), trim_mat, Vector3(72, 0, 0), true)
    var sw := Node3D.new(); sw.position = Vector3(0.38, 0.84, 0.32); sw.rotation_degrees = Vector3(-18, 0, 0); cab.add_child(sw)
    var rim := TorusMesh.new(); rim.inner_radius = 0.14; rim.outer_radius = 0.172; _part(sw, rim, Vector3.ZERO, pbr.perf_leather, Vector3(90, 0, 0), true)
    _cyl(sw, 0.056, 0.056, 0.04, Vector3.ZERO, trim_mat, Vector3(90, 0, 0), true)
    _box(sw, Vector3(0.28, 0.032, 0.02), Vector3.ZERO, pbr.brushed_alum, Vector3.ZERO, true); _box(sw, Vector3(0.035, 0.14, 0.02), Vector3(0, -0.07, 0), pbr.brushed_alum, Vector3.ZERO, true)
    _box(sw, Vector3(0.026, 0.034, 0.038), Vector3(0, 0.155, 0), brake_mat, Vector3.ZERO, true)
    for px in [0.11, -0.11]: _box(sw, Vector3(0.03, 0.08, 0.01), Vector3(px, 0.02, 0.04), pbr.brushed_alum, Vector3.ZERO, true) # Paddle shifters
    var skin := _std(Color(0.76, 0.56, 0.44), 0.0, 0.68); var jacket := _std(Color(0.15, 0.19, 0.27), 0.05, 0.85)
    var hand_l := Node3D.new(); hand_l.position = Vector3(0.15, 0.02, -0.02); sw.add_child(hand_l); _cap(hand_l, 0.032, 0.09, Vector3.ZERO, skin, Vector3.ZERO, true)
    var hand_r := Node3D.new(); hand_r.position = Vector3(-0.15, 0.02, -0.02); sw.add_child(hand_r)
    var gear_piv := Node3D.new(); gear_piv.position = Vector3(0.03, 0.63, 0.25); cab.add_child(gear_piv)
    _cyl(gear_piv, 0.014, 0.035, 0.12, Vector3(0, 0.05, 0), pbr.perf_leather, Vector3.ZERO, true)
    _cyl(gear_piv, 0.014, 0.016, 0.10, Vector3(0, 0.13, 0), pbr.brushed_alum, Vector3.ZERO, true)
    var gear_knob := _cap(gear_piv, 0.028, 0.06, Vector3(0, 0.19, 0), pbr.perf_leather, Vector3.ZERO, true)
    var hb_piv := Node3D.new(); hb_piv.position = Vector3(-0.08, 0.62, 0.04); cab.add_child(hb_piv)
    _cap(hb_piv, 0.020, 0.20, Vector3(0, 0.02, 0.09), trim_mat, Vector3(78, 0, 0), true)
    var ped_b := _box(cab, Vector3(0.08, 0.09, 0.02), Vector3(0.38, 0.44, 0.72), pbr.brushed_alum, Vector3(25, 0, 0), true)
    var ped_g := _box(cab, Vector3(0.055, 0.12, 0.02), Vector3(0.26, 0.43, 0.73), pbr.brushed_alum, Vector3(30, 0, 0), true)

    # Sculpted Driver ("Admi"): Contoured Torso, Neck, Hair + Sunglasses, Tapered Arms!
    var torso := Node3D.new(); torso.position = Vector3(0.38, 0.56, -0.24); root.add_child(torso)
    _part(torso, MeshBuilderClass.build_torso_mesh(0.21, 0.15, 0.44), Vector3.ZERO, jacket, Vector3(-10, 0, 0), true)
    _cyl(torso, 0.05, 0.06, 0.10, Vector3(0, 0.46, 0.03), skin, Vector3.ZERO, true)
    var head := Node3D.new(); head.position = Vector3(0, 0.58, 0.04); torso.add_child(head)
    var hm := SphereMesh.new(); hm.radius = 0.105; hm.height = 0.23; hm.radial_segments = 10; hm.rings = 5
    _part(head, hm, Vector3.ZERO, skin, Vector3.ZERO, true)
    _cap(head, 0.098, 0.14, Vector3(0, 0.04, -0.02), trim_mat, Vector3(75, 0, 0), true)
    _box(head, Vector3(0.15, 0.035, 0.04), Vector3(0, 0.01, 0.09), trim_mat, Vector3.ZERO, true)
    var sh_l := Node3D.new(); sh_l.position = Vector3(0.19, 0.36, 0.06); torso.add_child(sh_l)
    var sh_r := Node3D.new(); sh_r.position = Vector3(-0.19, 0.36, 0.06); torso.add_child(sh_r)
    var ua_mesh: ArrayMesh = MeshBuilderClass.build_limb_mesh(0.054, 0.044, 0.27)
    var fa_mesh: ArrayMesh = MeshBuilderClass.build_limb_mesh(0.044, 0.032, 0.27)
    var ua_l := _part(root, ua_mesh, Vector3.ZERO, jacket, Vector3.ZERO, true)
    var fa_l := _part(root, fa_mesh, Vector3.ZERO, jacket, Vector3.ZERO, true)
    var ua_r := _part(root, ua_mesh, Vector3.ZERO, jacket, Vector3.ZERO, true)
    var fa_r := _part(root, fa_mesh, Vector3.ZERO, jacket, Vector3.ZERO, true)
    var r_hand_vis := _cap(root, 0.032, 0.09, Vector3.ZERO, skin, Vector3.ZERO, true)
    return _finalize_ao_and_fx(car, root, {"body_root": root, "steer_wheel": sw, "cluster_vp": cvp, "cluster_ui": cui, "gear_piv": gear_piv, "gear_knob": gear_knob, "hb_piv": hb_piv, "ped_b": ped_b, "ped_g": ped_g, "driver_head": head, "torso": torso, "sh_l": sh_l, "sh_r": sh_r, "hand_l": hand_l, "hand_r": hand_r, "ua_l": ua_l, "fa_l": fa_l, "ua_r": ua_r, "fa_r": fa_r, "r_hand_vis": r_hand_vis, "wp_l": wp_l, "wp_r": wp_r, "mirror_vp": mvp, "mirror_cam": mcam, "mir_mat": mir_mat, "head_l": hl, "head_r": hr, "brake_mat": brake_mat, "rev_mat": rev_mat, "ind_l_mat": ind_l_mat, "ind_r_mat": ind_r_mat})
func _finalize_ao_and_fx(car: Node3D, root: Node3D, d: Dictionary) -> Dictionary:
    var sh_img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
    for y in 64:
        for x in 64: sh_img.set_pixel(x, y, Color(0, 0, 0, clampf(1.0 - smoothstep(0.30, 1.0, Vector2((x - 31.5) / 28.0, (y - 31.5) / 30.0).length()), 0.0, 1.0) * 0.72))
    var sh_m := StandardMaterial3D.new(); sh_m.albedo_texture = ImageTexture.create_from_image(sh_img); sh_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sh_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var c_ao := _part(root, PlaneMesh.new(), Vector3(0, 0.04, 0), sh_m, Vector3.ZERO, true); c_ao.scale = Vector3(1.22, 1.0, 2.50)
    var w_aos: Array = []
    for i in 4: var wa := _part(car, PlaneMesh.new(), Vector3.ZERO, sh_m, Vector3.ZERO, true); wa.scale = Vector3(0.32, 1.0, 0.46); wa.top_level = true; w_aos.append(wa)
    d["w_aos"] = w_aos; d["ex_pt"] = _make_smoke_pts(Vector3(0.55, 0.21, -2.38), Color(0.84, 0.87, 0.92, 0.09), 0.05); root.add_child(d["ex_pt"])
    d["sk_l"] = _make_smoke_pts(Vector3(0.90, 0.08, -1.36), Color(0.88, 0.89, 0.90, 0.36), 0.28); car.add_child(d["sk_l"])
    d["sk_r"] = _make_smoke_pts(Vector3(-0.90, 0.08, -1.36), Color(0.88, 0.89, 0.90, 0.36), 0.28); car.add_child(d["sk_r"])
    return d

func _make_smoke_pts(pos: Vector3, col: Color, rad: float) -> CPUParticles3D:
    var p := CPUParticles3D.new(); p.position = pos; p.amount = 14; p.lifetime = 0.7; p.local_coords = false
    var sm := SphereMesh.new(); sm.radius = rad; sm.height = rad * 2.0; sm.radial_segments = 6; sm.rings = 3
    var pm := StandardMaterial3D.new(); pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; pm.vertex_color_use_as_albedo = true
    sm.material = pm; p.mesh = sm; p.direction = Vector3(0, 0.25, -1); p.spread = 22.0; p.initial_velocity_min = 0.6; p.initial_velocity_max = 1.6
    p.gravity = Vector3(0, 0.45, 0); p.scale_amount_min = 0.6; p.scale_amount_max = 1.8
    var g := Gradient.new(); g.set_color(0, col); g.set_color(1, Color(col.r, col.g, col.b, 0.0)); p.color_ramp = g; return p

func attach_wheel_visual(w: Node3D, car: Node3D, pos: Vector3) -> Node3D:
    var tire_m: ArrayMesh = MeshBuilderClass.build_tire_lathe(0.36, 0.22, 0.25)
    _part(w, tire_m, Vector3.ZERO, pbr.tire_rubber)
    _cyl(w, 0.23, 0.23, 0.20, Vector3.ZERO, trim_mat, Vector3(0, 0, 90))
    _cyl(w, 0.16, 0.16, 0.22, Vector3.ZERO, pbr.brushed_alum, Vector3(0, 0, 90))
    _cyl(w, 0.055, 0.055, 0.26, Vector3.ZERO, trim_mat, Vector3(0, 0, 90))
    for i in 5:
        for sp in [-10.0, 10.0]:
            var a := deg_to_rad(i * 72.0 + sp)
            _box(w, Vector3(0.24, 0.022, 0.032), Vector3(0.02 * signf(pos.x), cos(a) * 0.125, sin(a) * 0.125), pbr.brushed_alum, Vector3(i * 72.0 + sp, 0, 0))
    var kn := Node3D.new(); kn.position = pos; car.add_child(kn)
    _cap(kn, 0.035, 0.11, Vector3(0.06 * signf(pos.x), 0.06, -0.12), brake_mat, Vector3(45, 0, 0), true)
    return kn

func _fit_glb(glb: Node3D) -> void:
    var mn := Vector3(1e9, 1e9, 1e9); var mx := Vector3(-1e9, -1e9, -1e9); var ok := false
    var st: Array = [glb]
    while not st.is_empty():
        var n: Node = st.pop_back()
        if n is MeshInstance3D and n.mesh != null:
            var ab: AABB = n.mesh.get_aabb()
            mn = mn.min(ab.position); mx = mx.max(ab.position + ab.size); ok = true
        for ch in n.get_children(): st.append(ch)
    if not ok: return
    var sz: Vector3 = mx - mn; var ml: float = maxf(sz.x, sz.z)
    if ml > 0.01:
        var sc: float = 4.35 / ml
        glb.scale = Vector3(sc, sc, sc)
        if sz.x > sz.z: glb.rotation_degrees.y = 90.0
        glb.position.y = -mn.y * sc + 0.04
