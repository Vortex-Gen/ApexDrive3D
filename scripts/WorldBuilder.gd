extends Node3D

const WorldPropsClass = preload("res://scripts/WorldProps.gd")
var pbr

func _ready() -> void:
    _build_terrain()
    _build_highways()
    _build_flyover()
    _build_academy_zone()
    var props = WorldPropsClass.new()
    props.pbr = pbr
    add_child(props)
    props.build_all()

func _build_terrain() -> void:
    var sb := StaticBody3D.new()
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = Vector3(1600, 2, 1600)
    cs.shape = bs
    cs.position = Vector3(0, -1.0, 0)
    sb.add_child(cs)
    var mi := MeshInstance3D.new()
    var pm := PlaneMesh.new()
    pm.size = Vector2(1600, 1600)
    pm.material = pbr.grass
    mi.mesh = pm
    sb.add_child(mi)
    add_child(sb)

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = sz
    bm.material = mat
    mi.mesh = bm
    mi.position = pos
    mi.rotation_degrees = rot
    parent.add_child(mi)

func _add_road_strip(pos: Vector3, size: Vector3, rot_deg: Vector3 = Vector3.ZERO, add_curbs: bool = true) -> void:
    var sb := StaticBody3D.new()
    sb.position = pos
    sb.rotation_degrees = rot_deg
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = size
    cs.shape = bs
    sb.add_child(cs)
    _add_box(sb, size, Vector3.ZERO, pbr.asphalt)

    var top_y := size.y * 0.5 + 0.018
    if add_curbs:
        # Crisp white outer edge lines + raised concrete curbs & gravel shoulders
        for sx in [-size.x * 0.5 + 0.5, size.x * 0.5 - 0.5]:
            _add_box(sb, Vector3(0.24, 0.02, size.z), Vector3(sx, top_y, 0), pbr.line_white)
        for sx in [-size.x * 0.5 - 0.9, size.x * 0.5 + 0.9]:
            _add_box(sb, Vector3(1.8, 0.22, size.z), Vector3(sx, size.y * 0.5 + 0.06, 0), pbr.curb)
            _add_box(sb, Vector3(1.4, 0.06, size.z), Vector3(sx + signf(sx) * 1.6, 0.0, 0), pbr.gravel)

    # Non-flickering Yellow Center Dashes via MultiMesh
    var dashes := int(size.z / 16.0)
    if dashes > 0:
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        var dm := BoxMesh.new()
        dm.size = Vector3(0.28, 0.025, 5.5)
        mm.mesh = dm
        mm.instance_count = dashes
        for i in dashes:
            mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, top_y + 0.004, -size.z * 0.5 + 8.0 + i * 16.0)))
        var mmi := MultiMeshInstance3D.new()
        mmi.multimesh = mm
        mmi.material_override = pbr.line_yellow
        sb.add_child(mmi)
    add_child(sb)

func _build_highways() -> void:
    _add_road_strip(Vector3(0, 0.02, 0), Vector3(22, 0.12, 1020))
    _add_road_strip(Vector3(-480, 0.02, 0), Vector3(22, 0.12, 982))
    _add_road_strip(Vector3(480, 0.02, 0), Vector3(22, 0.12, 982))
    _add_road_strip(Vector3(0, 0.035, 480), Vector3(22, 0.12, 982), Vector3(0, 90, 0))
    _add_road_strip(Vector3(0, 0.035, -480), Vector3(22, 0.12, 982), Vector3(0, 90, 0))
    _add_road_strip(Vector3(0, 0.028, 0), Vector3(18, 0.12, 960), Vector3(0, 90, 0), false)
    # Zebra Crosswalk Strips at Main Intersection
    for zp in [-12.5, 12.5]:
        for x_s in range(-8, 9, 2):
            _add_box(self, Vector3(0.9, 0.02, 3.2), Vector3(float(x_s), 0.10, zp), pbr.line_white)

func _build_flyover() -> void:
    _add_road_strip(Vector3(0, 2.35, 160), Vector3(14, 0.4, 42), Vector3(-6.8, 0, 0), false)
    _add_road_strip(Vector3(0, 4.70, 220), Vector3(14, 0.4, 82), Vector3.ZERO, false)
    _add_road_strip(Vector3(0, 2.35, 280), Vector3(14, 0.4, 42), Vector3(6.8, 0, 0), false)
    # Concrete Bridge Support Pillars
    for pz in [182.0, 220.0, 258.0]:
        for px in [-5.5, 5.5]:
            _add_box(self, Vector3(1.1, 4.6, 1.1), Vector3(px, 2.3, pz), pbr.concrete)

func _build_academy_zone() -> void:
    _add_road_strip(Vector3(-42, 0.02, 20), Vector3(54, 0.1, 130), Vector3.ZERO, false)
    var cone_m := StandardMaterial3D.new()
    cone_m.albedo_color = Color(0.98, 0.34, 0.04)
    cone_m.roughness = 0.45
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    var cm := CylinderMesh.new()
    cm.top_radius = 0.07
    cm.bottom_radius = 0.32
    cm.height = 0.82
    mm.mesh = cm
    var pts: Array[Vector3] = []
    for i in range(9):
        pts.append(Vector3(-42 + (-3.5 if i % 2 == 0 else 3.5), 0.45, -30 + i * 12))
    for cx in [-23.6, -20.4]:
        pts.append(Vector3(cx, 0.45, 20.5))
        pts.append(Vector3(cx, 0.45, 29.5))
    mm.instance_count = pts.size()
    for i in pts.size():
        mm.set_instance_transform(i, Transform3D(Basis(), pts[i]))
    var mmi := MultiMeshInstance3D.new()
    mmi.multimesh = mm
    mmi.material_override = cone_m
    add_child(mmi)
    var bay_m := StandardMaterial3D.new()
    bay_m.albedo_color = Color(0.15, 0.82, 0.48)
    for z_off in [-4.5, 4.5]:
        _add_box(self, Vector3(3.2, 0.03, 0.22), Vector3(-22, 0.09, 25 + z_off), bay_m)
