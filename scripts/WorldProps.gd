extends Node3D

var pbr

func build_all() -> void:
    _build_architecture()
    _build_trees_mm()
    _build_world_dressing_mm()

func _add_box_mesh(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> void:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new(); bm.size = sz; bm.material = mat
    mi.mesh = bm; mi.position = pos; parent.add_child(mi)

func _add_collider(pos: Vector3, sz: Vector3) -> void:
    var sb := StaticBody3D.new(); sb.position = pos
    var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = sz
    cs.shape = bs; sb.add_child(cs); add_child(sb)

func _build_architecture() -> void:
    var rng := RandomNumberGenerator.new(); rng.seed = 101
    var mats: Array = [pbr.facade_stucco, pbr.facade_brick, pbr.facade_glass]
    var awning_m := StandardMaterial3D.new(); awning_m.albedo_color = Color(0.12, 0.22, 0.34); awning_m.roughness = 0.72
    var ac_m := StandardMaterial3D.new(); ac_m.albedo_color = Color(0.72, 0.74, 0.76); ac_m.metallic = 0.4; ac_m.roughness = 0.5
    var parapet_m: Material = pbr.concrete

    for i in range(44):
        var side: float = -1.0 if i % 2 == 0 else 1.0
        var bx: float = side * rng.randf_range(31.0, 72.0)
        var bz: float = -380.0 + i * 18.0
        if (bx < 18.0 and bx > -82.0 and bz > -62.0 and bz < 100.0) or absf(bz) < 28.0:
            continue
        var h: float = rng.randf_range(14.0, 38.0)
        var w: float = rng.randf_range(13.0, 21.0)
        var d: float = rng.randf_range(13.0, 21.0)
        var fmat: Material = mats[i % mats.size()]

        var b := Node3D.new(); b.position = Vector3(bx, 0, bz)
        _add_collider(Vector3(bx, h * 0.5, bz), Vector3(w + 0.6, h, d + 0.6))
        _add_box_mesh(b, Vector3(w, h, d), Vector3(0, h * 0.5, 0), fmat)
        # Chamfered Corner Piers + Balcony Ledges + Parapet + Rooftop AC Units
        for px in [-w * 0.5, w * 0.5]:
            for pz in [-d * 0.5, d * 0.5]:
                _add_box_mesh(b, Vector3(0.9, h + 0.4, 0.9), Vector3(px, h * 0.5, pz), parapet_m)
        for by in range(6, int(h) - 3, 6):
            _add_box_mesh(b, Vector3(0.9, 0.28, d * 0.62), Vector3(-side * (w * 0.5 + 0.45), float(by), 0), parapet_m)
        _add_box_mesh(b, Vector3(w + 0.8, 0.55, d + 0.8), Vector3(0, h + 0.25, 0), parapet_m)
        _add_box_mesh(b, Vector3(w * 0.64, 4.4, d * 0.64), Vector3(0, h + 2.2, 0), fmat)
        _add_box_mesh(b, Vector3(2.2, 1.2, 1.6), Vector3(w * 0.16, h + 4.9, 0), ac_m)
        _add_box_mesh(b, Vector3(1.2, 0.9, 1.2), Vector3(-w * 0.16, h + 4.8, 0.8), ac_m)
        _add_box_mesh(b, Vector3(1.9, 0.18, d * 0.74), Vector3(-side * (w * 0.5 + 0.9), 3.3, 0), awning_m)
        _add_box_mesh(b, Vector3(w + 3.2, 1.3, 0.35), Vector3(0, 0.65, d * 0.5 + 1.6), parapet_m)
        add_child(b)

func _spawn_mm(mesh: Mesh, mat: Material, xfs: Array[Transform3D], cols: Array = [], cust: Array = []) -> void:
    if xfs.is_empty(): return
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.use_colors = not cols.is_empty()
    mm.use_custom_data = not cust.is_empty()
    mm.mesh = mesh
    mm.instance_count = xfs.size()
    for i in xfs.size():
        mm.set_instance_transform(i, xfs[i])
        if mm.use_colors: mm.set_instance_color(i, cols[i])
        if mm.use_custom_data: mm.set_instance_custom_data(i, cust[i])
    var mmi := MultiMeshInstance3D.new()
    mmi.multimesh = mm; mmi.material_override = mat; add_child(mmi)
func _build_trees_mm() -> void:
    var rng := RandomNumberGenerator.new(); rng.seed = 303
    var trunk_xfs: Array[Transform3D] = []; var leaf_xfs: Array[Transform3D] = []
    var leaf_cols: Array = []; var leaf_cust: Array = []
    var greens := [Color(0.22, 0.44, 0.16), Color(0.28, 0.52, 0.18), Color(0.18, 0.38, 0.14)]
    for z in range(-420, 440, 26):
        if absf(z) < 22.0 or (z > 125 and z < 315): continue
        for sx in [-17.8, 17.8]:
            if sx < 0 and z > -60 and z < 100: continue
            var sc: float = rng.randf_range(0.85, 1.25)
            var pos := Vector3(sx + rng.randf_range(-0.5, 0.5), 0.0, float(z))
            trunk_xfs.append(Transform3D(Basis().scaled(Vector3(sc, sc, sc)), pos + Vector3(0, 1.7 * sc, 0)))
            _add_collider(pos + Vector3(0, 1.5, 0), Vector3(0.55, 3.0, 0.55))
            for br_i in 3:
                var ba := deg_to_rad(br_i * 120.0 + rng.randf_range(-20, 20))
                var bb := Basis(Vector3.UP, ba) * Basis(Vector3.RIGHT, 0.55) * Basis().scaled(Vector3(0.5 * sc, 0.55 * sc, 0.5 * sc))
                trunk_xfs.append(Transform3D(bb, pos + Vector3(cos(ba) * 0.45, 2.9 * sc, sin(ba) * 0.45)))
            for off in [Vector3(0, 4.3, 0), Vector3(1.1, 3.4, 0.7), Vector3(-1.0, 3.5, -0.6), Vector3(0.3, 3.7, -1.1)]:
                for rot_y in [0.0, 1.05, 2.1]:
                    var ls: float = sc * rng.randf_range(1.6, 2.3)
                    leaf_xfs.append(Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(ls, ls * 0.9, ls)), pos + off * sc))
                    leaf_cols.append(greens[rng.randi() % greens.size()])
                    leaf_cust.append(Color(rng.randf(), 0, 0, 0))
    var tm := CylinderMesh.new(); tm.top_radius = 0.14; tm.bottom_radius = 0.28; tm.height = 3.4
    _spawn_mm(tm, pbr.wood, trunk_xfs)
    var qm := QuadMesh.new(); qm.size = Vector2(1.4, 1.4)
    _spawn_mm(qm, pbr.foliage_mat, leaf_xfs, leaf_cols, leaf_cust)

    var grass_xfs: Array[Transform3D] = []; var grass_cols: Array = []; var grass_cust: Array = []
    for z in range(-380, 380, 12):
        if absf(z) < 20.0 or (z > 130 and z < 310): continue
        for sx in [-14.2, 14.2]:
            var gs := rng.randf_range(0.7, 1.2)
            grass_xfs.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, PI)).scaled(Vector3(gs, gs * 0.6, gs)), Vector3(sx + rng.randf_range(-0.6, 0.6), 0.35, float(z))))
            grass_cols.append(greens[rng.randi() % greens.size()]); grass_cust.append(Color(rng.randf(), 0, 0, 0))
    _spawn_mm(qm, pbr.foliage_mat, grass_xfs, grass_cols, grass_cust)

func _build_world_dressing_mm() -> void:
    var pole_xfs: Array[Transform3D] = []; var arm_xfs: Array[Transform3D] = []; var head_xfs: Array[Transform3D] = []
    var pool_xfs: Array[Transform3D] = []; var bollard_xfs: Array[Transform3D] = []; var manhole_xfs: Array[Transform3D] = []
    var rail_xfs: Array[Transform3D] = []; var skid_xfs: Array[Transform3D] = []
    for z in range(-420, 440, 42):
        if absf(z) < 20.0 or (z > 128 and z < 312): continue
        for sx in [-12.2, 12.2]:
            var dir: float = -1.0 if sx > 0 else 1.0
            pole_xfs.append(Transform3D(Basis(), Vector3(sx, 3.2, float(z))))
            arm_xfs.append(Transform3D(Basis(), Vector3(sx + dir * 1.1, 6.3, float(z))))
            head_xfs.append(Transform3D(Basis(), Vector3(sx + dir * 2.1, 6.18, float(z))))
            pool_xfs.append(Transform3D(Basis(), Vector3(sx + dir * 2.8, 0.095, float(z))))
            _add_collider(Vector3(sx, 3.0, float(z)), Vector3(0.32, 6.0, 0.32))
        manhole_xfs.append(Transform3D(Basis(), Vector3(4.5, 0.092, float(z) + 10.0)))
        bollard_xfs.append(Transform3D(Basis(), Vector3(-11.4, 0.45, float(z) + 14.0)))
        bollard_xfs.append(Transform3D(Basis(), Vector3(11.4, 0.45, float(z) + 14.0)))
    for z in range(140, 304, 8):
        for gx in [-7.1, 7.1]:
            var gy: float = 5.2 if (z >= 180 and z <= 260) else (lerpf(0.55, 5.2, (z - 140.0) / 40.0) if z < 180 else lerpf(5.2, 0.55, (z - 260.0) / 40.0))
            rail_xfs.append(Transform3D(Basis(), Vector3(gx, gy, float(z))))
            _add_collider(Vector3(gx, gy, float(z)), Vector3(0.35, 0.9, 7.8))
    for z in [-30.0, 32.0, 455.0]:
        skid_xfs.append(Transform3D(Basis(Vector3.UP, 0.14), Vector3(3.2, 0.094, z)))
        skid_xfs.append(Transform3D(Basis(Vector3.UP, 0.14), Vector3(4.8, 0.094, z)))
    # Overhead Highway Sign Gantry at z = 95
    for sx in [-12.0, 12.0]: _add_box_mesh(self, Vector3(0.45, 7.0, 0.45), Vector3(sx, 3.5, 95.0), pbr.concrete)
    _add_box_mesh(self, Vector3(24.8, 0.55, 0.55), Vector3(0, 6.8, 95.0), pbr.concrete)
    var sign_m := StandardMaterial3D.new(); sign_m.albedo_color = Color(0.06, 0.34, 0.22); sign_m.roughness = 0.4
    _add_box_mesh(self, Vector3(9.5, 2.2, 0.14), Vector3(0, 6.8, 94.6), sign_m)

    var metal_m := StandardMaterial3D.new(); metal_m.albedo_color = Color(0.28, 0.31, 0.35); metal_m.metallic = 0.7; metal_m.roughness = 0.35
    var lamp_m := StandardMaterial3D.new(); lamp_m.albedo_color = Color(1.0, 0.94, 0.78); lamp_m.emission_enabled = true
    lamp_m.emission = Color(1.0, 0.90, 0.65); lamp_m.emission_energy_multiplier = 1.8
    var pool_m := StandardMaterial3D.new(); pool_m.albedo_color = Color(1.0, 0.90, 0.65, 0.10)
    pool_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; pool_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var dark_m := StandardMaterial3D.new(); dark_m.albedo_color = Color(0.09, 0.09, 0.10); dark_m.roughness = 0.85
    var pm := CylinderMesh.new(); pm.top_radius = 0.08; pm.bottom_radius = 0.14; pm.height = 6.4; _spawn_mm(pm, metal_m, pole_xfs)
    var am := BoxMesh.new(); am.size = Vector3(2.3, 0.10, 0.12); _spawn_mm(am, metal_m, arm_xfs)
    var hm := BoxMesh.new(); hm.size = Vector3(0.65, 0.14, 0.32); _spawn_mm(hm, lamp_m, head_xfs)
    var plm := PlaneMesh.new(); plm.size = Vector2(7.0, 7.0); _spawn_mm(plm, pool_m, pool_xfs)
    var bm := CylinderMesh.new(); bm.top_radius = 0.11; bm.bottom_radius = 0.12; bm.height = 0.9; _spawn_mm(bm, pbr.concrete, bollard_xfs)
    var mhm := CylinderMesh.new(); mhm.top_radius = 0.42; mhm.bottom_radius = 0.42; mhm.height = 0.02; _spawn_mm(mhm, metal_m, manhole_xfs)
    var rm := BoxMesh.new(); rm.size = Vector3(0.32, 0.85, 7.8); _spawn_mm(rm, pbr.concrete, rail_xfs)
    var skm := PlaneMesh.new(); skm.size = Vector2(0.36, 12.0); _spawn_mm(skm, dark_m, skid_xfs)
