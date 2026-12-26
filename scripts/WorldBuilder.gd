extends Node3D

const WorldPropsClass = preload("res://scripts/WorldProps.gd")
const MeshBuilderClass = preload("res://scripts/MeshBuilder.gd")
var pbr

func _ready() -> void:
    _build_terrain()
    _build_highways()
    _build_smooth_flyover()
    _build_academy_zone()
    var props = WorldPropsClass.new(); props.pbr = pbr; add_child(props); props.build_all()

func _build_terrain() -> void:
    var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1600, 2, 1600)
    cs.shape = bs; cs.position = Vector3(0, -1.0, 0); sb.add_child(cs)
    var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(1600, 1600); pm.material = pbr.grass
    mi.mesh = pm; sb.add_child(mi); add_child(sb)
    for bx in [-530.0, 530.0]:
        _add_box(self, Vector3(60, 10, 1100), Vector3(bx, 2.0, 0), pbr.grass, Vector3(0, 0, -12 if bx < 0 else 12))

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
    var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz; bm.material = mat
    mi.mesh = bm; mi.position = pos; mi.rotation_degrees = rot; parent.add_child(mi)

func _add_road_strip(pos: Vector3, size: Vector3, rot_deg: Vector3 = Vector3.ZERO, curb_gaps: Array = []) -> void:
    var sb := StaticBody3D.new(); sb.position = Vector3(pos.x, 0.06, pos.z); sb.rotation_degrees = rot_deg
    var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = size; cs.shape = bs; sb.add_child(cs)
    _add_box(sb, size, Vector3.ZERO, pbr.asphalt_mat)
    var top_y: float = size.y * 0.5 + 0.014
    if not curb_gaps.is_empty():
        for sx in [-size.x * 0.5 + 0.5, size.x * 0.5 - 0.5]:
            _add_box(sb, Vector3(0.24, 0.018, size.z), Vector3(sx, top_y, 0), pbr.line_white)
        for span in curb_gaps:
            var z0: float = span[0]; var z1: float = span[1]; var len_z: float = z1 - z0; var cz: float = (z0 + z1) * 0.5
            var sides: Array = span[2] if span.size() > 2 else [-1.0, 1.0]
            for sd in sides:
                var cx: float = sd * (size.x * 0.5 + 0.9)
                _add_box(sb, Vector3(1.8, 0.22, len_z), Vector3(cx, 0.06, cz), pbr.curb)
                _add_box(sb, Vector3(1.4, 0.06, len_z), Vector3(cx + sd * 1.6, 0.0, cz), pbr.gravel)
    var dashes: int = int(size.z / 16.0)
    if dashes > 0:
        var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
        var dm := BoxMesh.new(); dm.size = Vector3(0.28, 0.02, 5.5); mm.mesh = dm; mm.instance_count = dashes
        for i in dashes:
            var dz: float = -size.z * 0.5 + 8.0 + i * 16.0
            mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, top_y + 0.004, dz)))
        var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = pbr.line_yellow; sb.add_child(mmi)
    add_child(sb)

func _build_highways() -> void:
    # Split central boulevard & cross road cleanly around z=[-12..12] intersection (ZERO Z-fighting!)
    _add_road_strip(Vector3(0, 0, -261), Vector3(22, 0.12, 498), Vector3.ZERO, [[-249.0, 249.0, [-1.0, 1.0]]])
    _add_road_strip(Vector3(0, 0, 261), Vector3(22, 0.12, 498), Vector3.ZERO, [[-249.0, -180.0, [1.0]], [-180.0, 249.0, [-1.0, 1.0]]])
    _add_road_strip(Vector3(0, 0, 0), Vector3(24, 0.12, 24)) # Unified intersection hub
    _add_road_strip(Vector3(-252, 0, 0), Vector3(18, 0.12, 480), Vector3(0, 90, 0))
    _add_road_strip(Vector3(252, 0, 0), Vector3(18, 0.12, 480), Vector3(0, 90, 0))
    _add_road_strip(Vector3(-480, 0, 0), Vector3(22, 0.12, 982), Vector3.ZERO, [[-491.0, 491.0, [-1.0]]])
    _add_road_strip(Vector3(480, 0, 0), Vector3(22, 0.12, 982), Vector3.ZERO, [[-491.0, 491.0, [1.0]]])
    _add_road_strip(Vector3(0, 0, 480), Vector3(22, 0.12, 938), Vector3(0, 90, 0))
    _add_road_strip(Vector3(0, 0, -480), Vector3(22, 0.12, 938), Vector3(0, 90, 0))
    for zp in [-12.8, 12.8]:
        for x_s in range(-8, 9, 2): _add_box(self, Vector3(0.9, 0.015, 3.2), Vector3(float(x_s), 0.128, zp), pbr.line_white)

func _bridge_y(z: float) -> float:
    if z < 195.0: return 0.12 + 4.9 * (0.5 - 0.5 * cos(PI * clampf((z - 135.0) / 60.0, 0.0, 1.0)))
    if z <= 245.0: return 5.02
    return 0.12 + 4.9 * (0.5 + 0.5 * cos(PI * clampf((z - 245.0) / 60.0, 0.0, 1.0)))

func _build_smooth_flyover() -> void:
    var rows: Array = []
    for i in range(35):
        var z: float = 135.0 + float(i) * 5.0
        var y: float = _bridge_y(z)
        rows.append([Vector3(7.0, y, z), Vector3(0.0, y, z), Vector3(-7.0, y, z)])
    var deck_m: ArrayMesh = MeshBuilderClass.loft_grid(rows, false)
    var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var col := ConcavePolygonShape3D.new()
    col.set_faces(deck_m.get_faces()); cs.shape = col; sb.add_child(cs)
    var mi := MeshInstance3D.new(); mi.mesh = deck_m; mi.material_override = pbr.asphalt_mat; sb.add_child(mi); add_child(sb)
    for pz in [182.0, 220.0, 258.0]:
        for px in [-5.5, 5.5]: _add_box(self, Vector3(1.1, _bridge_y(pz), 1.1), Vector3(px, _bridge_y(pz) * 0.5, pz), pbr.concrete)

func _build_academy_zone() -> void:
    _add_road_strip(Vector3(-42, 0, 20), Vector3(54, 0.12, 130), Vector3.ZERO)
    var cone_m := StandardMaterial3D.new(); cone_m.albedo_color = Color(0.98, 0.34, 0.04); cone_m.roughness = 0.42
    var band_m := StandardMaterial3D.new(); band_m.albedo_color = Color(0.96, 0.96, 0.98)
    var pts: Array[Vector3] = []
    for i in range(9): pts.append(Vector3(-42 + (-3.5 if i % 2 == 0 else 3.5), 0.53, -30 + i * 12))
    for cx in [-23.6, -20.4]: pts.append(Vector3(cx, 0.53, 20.5)); pts.append(Vector3(cx, 0.53, 29.5))
    var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
    var cm := CylinderMesh.new(); cm.top_radius = 0.07; cm.bottom_radius = 0.32; cm.height = 0.82
    mm.mesh = cm; mm.instance_count = pts.size()
    for i in pts.size(): mm.set_instance_transform(i, Transform3D(Basis(), pts[i]))
    var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = cone_m; add_child(mmi)
    var bay_m := StandardMaterial3D.new(); bay_m.albedo_color = Color(0.15, 0.82, 0.48)
    for z_off in [-4.5, 4.5]: _add_box(self, Vector3(3.2, 0.02, 0.22), Vector3(-22, 0.13, 25 + z_off), bay_m)
