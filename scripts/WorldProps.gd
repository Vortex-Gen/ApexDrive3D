extends Node3D

var pbr

func build_all() -> void:
    _build_architecture()
    _build_trees_mm()
    _build_street_props_mm()

func _add_box_mesh(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> void:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = sz
    bm.material = mat
    mi.mesh = bm
    mi.position = pos
    parent.add_child(mi)

func _add_collider(pos: Vector3, sz: Vector3) -> void:
    var sb := StaticBody3D.new()
    sb.position = pos
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = sz
    cs.shape = bs
    sb.add_child(cs)
    add_child(sb)

func _build_architecture() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 101
    var mats := [pbr.facade_stucco, pbr.facade_brick, pbr.facade_glass]
    var awning_m := StandardMaterial3D.new()
    awning_m.albedo_color = Color(0.14, 0.24, 0.36)
    awning_m.roughness = 0.7
    var parapet_m := pbr.concrete

    for i in range(44):
        var side := -1.0 if i % 2 == 0 else 1.0
        var bx := side * rng.randf_range(30.0, 72.0)
        var bz := -380.0 + i * 18.0
        if bx < 18.0 and bx > -82.0 and bz > -62.0 and bz < 100.0:
            continue
        if absf(bz) < 28.0:
            continue
        var h := rng.randf_range(12.0, 34.0)
        var w := rng.randf_range(12.0, 20.0)
        var d := rng.randf_range(12.0, 20.0)
        var fmat: Material = mats[i % mats.size()]

        var b := Node3D.new()
        b.position = Vector3(bx, 0, bz)
        _add_collider(Vector3(bx, h * 0.5, bz), Vector3(w, h, d))
        _add_box_mesh(b, Vector3(w, h, d), Vector3(0, h * 0.5, 0), fmat)
        # Setback upper floor + cornice + roof parapet + rooftop AC/tank
        _add_box_mesh(b, Vector3(w + 0.7, 0.45, d + 0.7), Vector3(0, h + 0.22, 0), parapet_m)
        _add_box_mesh(b, Vector3(w * 0.65, 4.2, d * 0.65), Vector3(0, h + 2.1, 0), fmat)
        _add_box_mesh(b, Vector3(2.2, 1.3, 1.8), Vector3(w * 0.16, h + 4.85, 0), parapet_m)
        # Ground-floor storefront awning + compound wall
        var aw_x := -side * (w * 0.5 + 0.9)
        _add_box_mesh(b, Vector3(1.8, 0.18, d * 0.75), Vector3(aw_x, 3.3, 0), awning_m)
        _add_box_mesh(b, Vector3(w + 3.2, 1.4, 0.35), Vector3(0, 0.7, d * 0.5 + 1.6), parapet_m)
        add_child(b)

func _spawn_mm(mesh: Mesh, mat: Material, xfs: Array[Transform3D], cols: Array[Color] = []) -> void:
    if xfs.is_empty():
        return
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.use_colors = not cols.is_empty()
    mm.mesh = mesh
    mm.instance_count = xfs.size()
    for i in xfs.size():
        mm.set_instance_transform(i, xfs[i])
        if mm.use_colors:
            mm.set_instance_color(i, cols[i])
    var mmi := MultiMeshInstance3D.new()
    mmi.multimesh = mm
    mmi.material_override = mat
    add_child(mmi)
func _build_trees_mm() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 303
    var trunk_xfs: Array[Transform3D] = []
    var leaf_xfs: Array[Transform3D] = []
    var leaf_cols: Array[Color] = []
    var greens := [Color(0.14, 0.38, 0.14), Color(0.18, 0.44, 0.16), Color(0.12, 0.32, 0.13)]

    for z in range(-420, 440, 28):
        if absf(z) < 22.0 or (z > 125 and z < 315):
            continue
        for sx in [-17.5, 17.5]:
            if sx < 0 and z > -60 and z < 100:
                continue
            var sc := rng.randf_range(0.85, 1.25)
            var pos := Vector3(sx + rng.randf_range(-0.6, 0.6), 0.0, float(z))
            var tr_xf := Transform3D(Basis().scaled(Vector3(sc, sc, sc)), pos + Vector3(0, 1.7 * sc, 0))
            trunk_xfs.append(tr_xf)
            _add_collider(pos + Vector3(0, 1.5, 0), Vector3(0.6, 3.0, 0.6))
            for off in [Vector3(0, 3.8, 0), Vector3(0.9, 3.2, 0.6), Vector3(-0.8, 3.1, -0.5)]:
                var ls := sc * rng.randf_range(0.85, 1.15)
                leaf_xfs.append(Transform3D(Basis().scaled(Vector3(ls, ls * 0.82, ls)), pos + off * sc))
                leaf_cols.append(greens[rng.randi() % greens.size()])

    var tm := CylinderMesh.new()
    tm.top_radius = 0.16
    tm.bottom_radius = 0.30
    tm.height = 3.4
    _spawn_mm(tm, pbr.wood, trunk_xfs)
    var lm := SphereMesh.new()
    lm.radius = 1.65
    lm.radial_segments = 10
    lm.rings = 6
    _spawn_mm(lm, pbr.foliage, leaf_xfs, leaf_cols)

func _build_street_props_mm() -> void:
    var pole_xfs: Array[Transform3D] = []
    var arm_xfs: Array[Transform3D] = []
    var head_xfs: Array[Transform3D] = []
    var rail_xfs: Array[Transform3D] = []

    for z in range(-420, 440, 42):
        if absf(z) < 20.0 or (z > 128 and z < 312):
            continue
        for sx in [-12.2, 12.2]:
            var dir := -1.0 if sx > 0 else 1.0
            pole_xfs.append(Transform3D(Basis(), Vector3(sx, 3.2, float(z))))
            arm_xfs.append(Transform3D(Basis(), Vector3(sx + dir * 1.1, 6.3, float(z))))
            head_xfs.append(Transform3D(Basis(), Vector3(sx + dir * 2.1, 6.18, float(z))))
            _add_collider(Vector3(sx, 3.0, float(z)), Vector3(0.32, 6.0, 0.32))

    # Concrete Guardrails along Flyover Ramp & Outer Highway Corners
    for z in range(140, 304, 8):
        for gx in [-7.1, 7.1]:
            var gy := 0.55 if (z < 180 or z > 260) else 5.2
            if z >= 140 and z < 180:
                gy = lerpf(0.55, 5.2, (z - 140.0) / 40.0)
            elif z > 260 and z <= 300:
                gy = lerpf(5.2, 0.55, (z - 260.0) / 40.0)
            rail_xfs.append(Transform3D(Basis(), Vector3(gx, gy, float(z))))
            _add_collider(Vector3(gx, gy, float(z)), Vector3(0.35, 0.9, 7.8))

    var metal_m := StandardMaterial3D.new()
    metal_m.albedo_color = Color(0.28, 0.31, 0.35)
    metal_m.metallic = 0.7
    metal_m.roughness = 0.35
    var lamp_m := StandardMaterial3D.new()
    lamp_m.albedo_color = Color(1.0, 0.94, 0.78)
    lamp_m.emission_enabled = true
    lamp_m.emission = Color(1.0, 0.90, 0.65)
    lamp_m.emission_energy_multiplier = 1.8

    var pm := CylinderMesh.new()
    pm.top_radius = 0.08
    pm.bottom_radius = 0.14
    pm.height = 6.4
    _spawn_mm(pm, metal_m, pole_xfs)
    var am := BoxMesh.new()
    am.size = Vector3(2.3, 0.10, 0.12)
    _spawn_mm(am, metal_m, arm_xfs)
    var hm := BoxMesh.new()
    hm.size = Vector3(0.65, 0.14, 0.32)
    _spawn_mm(hm, lamp_m, head_xfs)
    var rm := BoxMesh.new()
    rm.size = Vector3(0.32, 0.85, 7.8)
    _spawn_mm(rm, pbr.concrete, rail_xfs)
