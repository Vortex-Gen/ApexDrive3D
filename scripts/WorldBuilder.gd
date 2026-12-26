extends Node3D

const WorldPropsClass = preload("res://scripts/WorldProps.gd")
var pbr

func _ready() -> void:
    _build_terrain()
    _build_highways()
    _build_flyover()
    _build_academy_zone()
    var props = WorldPropsClass.new()
    props.pbr = pbr; add_child(props); props.build_all()

func _build_terrain() -> void:
    var sb := StaticBody3D.new()
    var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1600, 2, 1600)
    cs.shape = bs; cs.position = Vector3(0, -1.0, 0); sb.add_child(cs)
    var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(1600, 1600); pm.material = pbr.grass
    mi.mesh = pm; sb.add_child(mi); add_child(sb)
    # Gentle fBM-inspired sloped roadside terrain berms outside outer loop
    for bx in [-530.0, 530.0]:
        _add_box(self, Vector3(60, 10, 1100), Vector3(bx, 2.0, 0), pbr.grass, Vector3(0, 0, -12 if bx < 0 else 12))

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
    var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz; bm.material = mat
    mi.mesh = bm; mi.position = pos; mi.rotation_degrees = rot; parent.add_child(mi)

func _add_road_strip(pos: Vector3, size: Vector3, rot_deg: Vector3 = Vector3.ZERO, add_curbs: bool = true) -> void:
    var sb := StaticBody3D.new(); sb.position = pos; sb.rotation_degrees = rot_deg
    var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = size; cs.shape = bs; sb.add_child(cs)
    _add_box(sb, size, Vector3.ZERO, pbr.asphalt_mat)
    var top_y: float = size.y * 0.5 + 0.018
    if add_curbs:
        for sx in [-size.x * 0.5 + 0.5, size.x * 0.5 - 0.5]:
            _add_box(sb, Vector3(0.24, 0.02, size.z), Vector3(sx, top_y, 0), pbr.line_white)
        for sx in [-size.x * 0.5 - 0.9, size.x * 0.5 + 0.9]:
            _add_box(sb, Vector3(1.8, 0.22, size.z), Vector3(sx, size.y * 0.5 + 0.06, 0), pbr.curb)
            _add_box(sb, Vector3(1.4, 0.06, size.z), Vector3(sx + signf(sx) * 1.6, 0.0, 0), pbr.gravel)
    var dashes: int = int(size.z / 16.0)
    if dashes > 0:
        var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
        var dm := BoxMesh.new(); dm.size = Vector3(0.28, 0.025, 5.5); mm.mesh = dm; mm.instance_count = dashes
        for i in dashes: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, top_y + 0.004, -size.z * 0.5 + 8.0 + i * 16.0)))
        var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = pbr.line_yellow; sb.add_child(mmi)
        # Cat's-eye road reflectors
        var cmm := MultiMesh.new(); cmm.transform_format = MultiMesh.TRANSFORM_3D
        var cm := BoxMesh.new(); cm.size = Vector3(0.14, 0.035, 0.14); cmm.mesh = cm; cmm.instance_count = dashes
        for i in dashes: cmm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, top_y + 0.018, -size.z * 0.5 + 12.0 + i * 16.0)))
        var cm_mat := StandardMaterial3D.new(); cm_mat.albedo_color = Color(1.0, 0.8, 0.2)
        cm_mat.emission_enabled = true; cm_mat.emission = Color(1.0, 0.72, 0.15); cm_mat.emission_energy_multiplier = 1.6
        var cmmi := MultiMeshInstance3D.new(); cmmi.multimesh = cmm; cmmi.material_override = cm_mat; sb.add_child(cmmi)
    add_child(sb)

func _build_highways() -> void:
    _add_road_strip(Vector3(0, 0.02, 0), Vector3(22, 0.12, 1020))
    _add_road_strip(Vector3(-480, 0.02, 0), Vector3(22, 0.12, 982))
    _add_road_strip(Vector3(480, 0.02, 0), Vector3(22, 0.12, 982))
    _add_road_strip(Vector3(0, 0.035, 480), Vector3(22, 0.12, 982), Vector3(0, 90, 0))
    _add_road_strip(Vector3(0, 0.035, -480), Vector3(22, 0.12, 982), Vector3(0, 90, 0))
    _add_road_strip(Vector3(0, 0.028, 0), Vector3(18, 0.12, 960), Vector3(0, 90, 0), false)
    for zp in [-12.5, 12.5]:
        for x_s in range(-8, 9, 2): _add_box(self, Vector3(0.9, 0.02, 3.2), Vector3(float(x_s), 0.10, zp), pbr.line_white)

func _build_flyover() -> void:
    _add_road_strip(Vector3(0, 2.35, 160), Vector3(14, 0.4, 42), Vector3(-6.8, 0, 0), false)
    _add_road_strip(Vector3(0, 4.70, 220), Vector3(14, 0.4, 82), Vector3.ZERO, false)
    _add_road_strip(Vector3(0, 2.35, 280), Vector3(14, 0.4, 42), Vector3(6.8, 0, 0), false)
    for pz in [182.0, 220.0, 258.0]:
        for px in [-5.5, 5.5]: _add_box(self, Vector3(1.1, 4.6, 1.1), Vector3(px, 2.3, pz), pbr.concrete)

func _build_academy_zone() -> void:
    _add_road_strip(Vector3(-42, 0.02, 20), Vector3(54, 0.1, 130), Vector3.ZERO, false)
    var cone_m := StandardMaterial3D.new(); cone_m.albedo_color = Color(0.98, 0.34, 0.04); cone_m.roughness = 0.42
    var band_m := StandardMaterial3D.new(); band_m.albedo_color = Color(0.96, 0.96, 0.98); band_m.emission_enabled = true
    band_m.emission = Color(0.9, 0.92, 1.0); band_m.emission_energy_multiplier = 0.35
    var pts: Array[Vector3] = []
    for i in range(9): pts.append(Vector3(-42 + (-3.5 if i % 2 == 0 else 3.5), 0.45, -30 + i * 12))
    for cx in [-23.6, -20.4]: pts.append(Vector3(cx, 0.45, 20.5)); pts.append(Vector3(cx, 0.45, 29.5))
    var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
    var cm := CylinderMesh.new(); cm.top_radius = 0.07; cm.bottom_radius = 0.32; cm.height = 0.82
    mm.mesh = cm; mm.instance_count = pts.size()
    var bmm := MultiMesh.new(); bmm.transform_format = MultiMesh.TRANSFORM_3D
    var bm := CylinderMesh.new(); bm.top_radius = 0.17; bm.bottom_radius = 0.21; bm.height = 0.16
    bmm.mesh = bm; bmm.instance_count = pts.size()
    for i in pts.size():
        mm.set_instance_transform(i, Transform3D(Basis(), pts[i]))
        bmm.set_instance_transform(i, Transform3D(Basis(), pts[i] + Vector3(0, 0.06, 0)))
    var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = cone_m; add_child(mmi)
    var bmmi := MultiMeshInstance3D.new(); bmmi.multimesh = bmm; bmmi.material_override = band_m; add_child(bmmi)
    var bay_m := StandardMaterial3D.new(); bay_m.albedo_color = Color(0.15, 0.82, 0.48)
    for z_off in [-4.5, 4.5]: _add_box(self, Vector3(3.2, 0.03, 0.22), Vector3(-22, 0.09, 25 + z_off), bay_m)
