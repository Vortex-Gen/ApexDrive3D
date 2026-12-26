extends RefCounted

const MeshBuilderClass = preload("res://scripts/MeshBuilder.gd")
const AssetLoaderClass = preload("res://scripts/AssetLoader.gd")

var paint_mat: StandardMaterial3D; var trim_mat: StandardMaterial3D; var brake_mat: StandardMaterial3D
var ind_l_mat: StandardMaterial3D; var ind_r_mat: StandardMaterial3D; var pbr

func _init(pbr_ref) -> void:
    pbr = pbr_ref; paint_mat = StandardMaterial3D.new(); paint_mat.albedo_color = Color(0.84, 0.08, 0.12)
    paint_mat.metallic = 0.85; paint_mat.roughness = 0.14; paint_mat.clearcoat_enabled = true; paint_mat.clearcoat_roughness = 0.05
    trim_mat = _std(Color(0.07, 0.075, 0.09), 0.2, 0.72); brake_mat = _emit(Color(0.68, 0.04, 0.04), Color(1.0, 0.08, 0.06), 0.5)
    ind_l_mat = _emit(Color(0.55, 0.32, 0.02), Color(1.0, 0.52, 0.0), 0.0); ind_r_mat = ind_l_mat.duplicate()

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
func _cap(p: Node3D, r: float, h: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var cm := CapsuleMesh.new(); cm.radius = r; cm.height = h; cm.radial_segments = 10; cm.rings = 3; return _part(p, cm, pos, mat, rot)

func build_bike(bike: Node3D, model_key: String = "superbike") -> Dictionary:
    var body_root := Node3D.new(); bike.add_child(body_root)
    var glb := AssetLoaderClass.instantiate_model("bikes", model_key, 150.0, false)
    if glb != null: body_root.add_child(glb)
    else:
        var t_rows: Array = []
        for p in [[0.72, 0.72, 0.21], [0.56, 0.88, 0.24], [0.34, 0.96, 0.24], [0.12, 0.92, 0.18], [-0.08, 0.78, 0.14]]:
            var z: float = p[0]; var y: float = p[1]; var w: float = p[2]
            t_rows.append(MeshBuilderClass.catmull_row([Vector3(w, y - 0.14, z), Vector3(w * 0.55, y, z), Vector3(0.0, y + 0.035, z), Vector3(-w * 0.55, y, z), Vector3(-w, y - 0.14, z)], 2))
        _part(body_root, MeshBuilderClass.loft_grid(t_rows, false), Vector3.ZERO, paint_mat)
        _cap(body_root, 0.16, 0.54, Vector3(0, 0.45, 0.02), trim_mat, Vector3(90, 0, 0))
        _cap(body_root, 0.12, 0.60, Vector3(0, 0.74, -0.34), pbr.perf_leather, Vector3(84, 0, 0))
        _cap(body_root, 0.10, 0.54, Vector3(0, 0.84, -0.78), paint_mat, Vector3(70, 0, 0))
        _cap(body_root, 0.18, 0.44, Vector3(0, 0.76, 0.64), paint_mat, Vector3(114, 0, 0))
        _box(body_root, Vector3(0.34, 0.26, 0.03), Vector3(0, 1.03, 0.66), pbr.windshield_mat, Vector3(-38, 0, 0), true)
        _box(body_root, Vector3(0.05, 0.08, 0.64), Vector3(0.14, 0.36, -0.46), trim_mat)
        _box(body_root, Vector3(0.05, 0.08, 0.64), Vector3(-0.14, 0.36, -0.46), trim_mat)
        _cyl(body_root, 0.042, 0.055, 0.74, Vector3(0.22, 0.34, -0.52), pbr.brushed_alum, Vector3(78, 0, 0))
        _cyl(body_root, 0.042, 0.055, 0.74, Vector3(-0.22, 0.34, -0.52), pbr.brushed_alum, Vector3(78, 0, 0))
    var fork_pivot := Node3D.new(); fork_pivot.position = Vector3(0, 0.80, 0.64); body_root.add_child(fork_pivot)
    _cyl(fork_pivot, 0.026, 0.026, 0.68, Vector3(0.11, -0.22, 0.12), pbr.brushed_alum, Vector3(-22, 0, 0))
    _cyl(fork_pivot, 0.026, 0.026, 0.68, Vector3(-0.11, -0.22, 0.12), pbr.brushed_alum, Vector3(-22, 0, 0))
    _cyl(fork_pivot, 0.017, 0.017, 0.70, Vector3(0, 0.15, -0.02), trim_mat, Vector3(0, 0, 90))
    var grip_l := Node3D.new(); grip_l.position = Vector3(0.30, 0.15, -0.02); fork_pivot.add_child(grip_l)
    var grip_r := Node3D.new(); grip_r.position = Vector3(-0.30, 0.15, -0.02); fork_pivot.add_child(grip_r)
    _box(fork_pivot, Vector3(0.20, 0.10, 0.03), Vector3(0, 0.16, 0.06), trim_mat, Vector3(-28, 0, 0), true)
    var dash_lbl := Label3D.new(); dash_lbl.text = "000\n1 | 0°"; dash_lbl.font_size = 24; dash_lbl.pixel_size = 0.0020
    dash_lbl.modulate = Color(0.35, 0.92, 1.0); dash_lbl.position = Vector3(0, 0.17, 0.04); dash_lbl.rotation_degrees = Vector3(28, 180, 0); fork_pivot.add_child(dash_lbl)
    _box(body_root, Vector3(0.24, 0.10, 0.08), Vector3(0, 0.78, 0.86), _emit(Color(0.96, 0.98, 1.0), Color(0.92, 0.96, 1.0), 1.8))
    var head_l := SpotLight3D.new(); head_l.position = Vector3(0, 0.78, 0.92); head_l.rotation_degrees = Vector3(-4, 180, 0)
    head_l.spot_range = 42.0; head_l.spot_angle = 32.0; head_l.light_energy = 0.0; body_root.add_child(head_l)
    _box(body_root, Vector3(0.20, 0.07, 0.06), Vector3(0, 0.86, -1.04), brake_mat)
    _box(body_root, Vector3(0.08, 0.05, 0.06), Vector3(0.16, 0.80, -1.00), ind_l_mat); _box(body_root, Vector3(0.08, 0.05, 0.06), Vector3(-0.16, 0.80, -1.00), ind_r_mat)
    return _build_rider_and_ao(bike, body_root, fork_pivot, grip_l, grip_r, dash_lbl, head_l)
func _build_rider_and_ao(bike: Node3D, body_root: Node3D, fork_pivot: Node3D, grip_l: Node3D, grip_r: Node3D, dash_lbl: Label3D, head_l: SpotLight3D) -> Dictionary:
    var suit := _std(Color(0.12, 0.13, 0.16), 0.1, 0.72); var visor := _std(Color(0.04, 0.06, 0.10), 0.85, 0.08)
    var r_torso := Node3D.new(); r_torso.position = Vector3(0, 0.76, -0.30); body_root.add_child(r_torso)
    _part(r_torso, MeshBuilderClass.build_torso_mesh(0.20, 0.14, 0.44), Vector3.ZERO, suit, Vector3(34, 0, 0))
    var helmet := Node3D.new(); helmet.position = Vector3(0, 0.42, 0.25); r_torso.add_child(helmet)
    var hm := SphereMesh.new(); hm.radius = 0.135; hm.height = 0.28; hm.radial_segments = 12; hm.rings = 6; _part(helmet, hm, Vector3.ZERO, paint_mat)
    _cyl(helmet, 0.125, 0.125, 0.08, Vector3(0, 0.01, 0.03), visor) # Curved wrap visor
    var sh_l := Node3D.new(); sh_l.position = Vector3(0.18, 0.34, 0.14); r_torso.add_child(sh_l)
    var sh_r := Node3D.new(); sh_r.position = Vector3(-0.18, 0.34, 0.14); r_torso.add_child(sh_r)
    var uam: ArrayMesh = MeshBuilderClass.build_limb_mesh(0.050, 0.042, 0.28)
    var fam: ArrayMesh = MeshBuilderClass.build_limb_mesh(0.042, 0.030, 0.28)
    var ua_l := _part(body_root, uam, Vector3.ZERO, suit); var fa_l := _part(body_root, fam, Vector3.ZERO, suit)
    var ua_r := _part(body_root, uam, Vector3.ZERO, suit); var fa_r := _part(body_root, fam, Vector3.ZERO, suit)
    for sx in [1.0, -1.0]:
        _cap(r_torso, 0.068, 0.38, Vector3(sx * 0.18, -0.02, 0.10), suit, Vector3(68, sx * 18, 0))
        _cap(r_torso, 0.052, 0.38, Vector3(sx * 0.20, -0.24, 0.06), trim_mat, Vector3(-16, 0, 0))
    var sh_img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
    for y in 64:
        for x in 64: sh_img.set_pixel(x, y, Color(0, 0, 0, clampf(1.0 - smoothstep(0.28, 1.0, Vector2((x - 31.5) / 28.0, (y - 31.5) / 30.0).length()), 0.0, 1.0) * 0.72))
    var sh_m := StandardMaterial3D.new(); sh_m.albedo_texture = ImageTexture.create_from_image(sh_img)
    sh_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sh_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var w_aos: Array = []
    for i in 2: var wa := _part(bike, PlaneMesh.new(), Vector3.ZERO, sh_m, Vector3.ZERO, true); wa.scale = Vector3(0.22, 1.0, 0.42); wa.top_level = true; w_aos.append(wa)
    var ex_pt := CPUParticles3D.new(); ex_pt.position = Vector3(0.22, 0.32, -0.92); ex_pt.amount = 10; ex_pt.lifetime = 0.55; ex_pt.local_coords = false
    var sm := SphereMesh.new(); sm.radius = 0.10; sm.height = 0.20; var pm := StandardMaterial3D.new()
    pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; pm.vertex_color_use_as_albedo = true
    sm.material = pm; ex_pt.mesh = sm; ex_pt.direction = Vector3(0, 0.25, -1); ex_pt.initial_velocity_min = 0.6; ex_pt.initial_velocity_max = 1.4
    var g := Gradient.new(); g.set_color(0, Color(0.85, 0.88, 0.92, 0.22)); g.set_color(1, Color(0.85, 0.88, 0.92, 0.0)); ex_pt.color_ramp = g; body_root.add_child(ex_pt)
    return {"body_root": body_root, "fork_pivot": fork_pivot, "dash_lbl": dash_lbl, "head_l": head_l, "r_torso": r_torso, "helmet": helmet, "sh_l": sh_l, "sh_r": sh_r, "grip_l": grip_l, "grip_r": grip_r, "ua_l": ua_l, "fa_l": fa_l, "ua_r": ua_r, "fa_r": fa_r, "w_aos": w_aos, "ex_pt": ex_pt}

func attach_bike_wheel(w: Node3D, bike: Node3D, pos: Vector3) -> Node3D:
    _part(w, MeshBuilderClass.build_tire_lathe(0.33, 0.20, 0.16), Vector3.ZERO, pbr.tire_rubber)
    _cyl(w, 0.21, 0.21, 0.12, Vector3.ZERO, trim_mat, Vector3(0, 0, 90))
    _cyl(w, 0.15, 0.15, 0.14, Vector3.ZERO, pbr.brushed_alum, Vector3(0, 0, 90))
    for i in 5:
        for sp in [-10.0, 10.0]:
            var a := deg_to_rad(i * 72.0 + sp)
            _box(w, Vector3(0.18, 0.02, 0.025), Vector3(0, cos(a) * 0.10, sin(a) * 0.10), pbr.brushed_alum, Vector3(i * 72.0 + sp, 0, 0))
    var kn := Node3D.new(); kn.position = pos; bike.add_child(kn)
    _cap(kn, 0.028, 0.08, Vector3(0.05, 0.07, -0.09), brake_mat, Vector3(45, 0, 0), true)
    return kn
