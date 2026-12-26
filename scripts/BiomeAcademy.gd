extends RefCounted

const MeshBuilderClass = preload("res://scripts/MeshBuilder.gd")

static func build(parent: Node3D, pbr, bm, props_helper) -> void:
    # Central 4-way city spine through (0,0) + flush curbs
    props_helper.add_road(parent, Vector3(0, 0, -131), Vector3(22, 0.12, 238), [[-119.0, 119.0, [-1.0, 1.0]]])
    props_helper.add_road(parent, Vector3(0, 0, 66), Vector3(22, 0.12, 108), [[-54.0, 54.0, [1.0]]])
    props_helper.add_road(parent, Vector3(0, 0, 0), Vector3(24, 0.12, 24), [])
    props_helper.add_road(parent, Vector3(-131, 0, 0), Vector3(18, 0.12, 238), [], Vector3(0, 90, 0))
    props_helper.add_road(parent, Vector3(131, 0, 0), Vector3(18, 0.12, 238), [], Vector3(0, 90, 0))
    for zp in [-12.8, 12.8]:
        for xs in range(-8, 9, 2): props_helper.add_box(parent, Vector3(0.9, 0.015, 3.2), Vector3(float(xs), 0.128, zp), pbr.line_white)

    # Smooth Cosine Flyover z = 120..240 (flush at z=240 into Highway!)
    var rows: Array = []
    for i in range(25):
        var z: float = 120.0 + float(i) * 5.0
        var y: float = _bridge_y(z)
        rows.append([Vector3(7.0, y, z), Vector3(0.0, y, z), Vector3(-7.0, y, z)])
    var deck_m: ArrayMesh = MeshBuilderClass.loft_grid(rows, true)
    var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var col := ConcavePolygonShape3D.new()
    col.set_faces(deck_m.get_faces()); cs.shape = col; sb.add_child(cs)
    var mi := MeshInstance3D.new(); mi.mesh = deck_m; mi.material_override = pbr.asphalt_mat; sb.add_child(mi); parent.add_child(sb)
    for pz in [160.0, 180.0, 200.0]:
        for px in [-5.5, 5.5]: props_helper.add_box(parent, Vector3(1.1, _bridge_y(pz), 1.1), Vector3(px, _bridge_y(pz) * 0.5, pz), pbr.concrete)
    props_helper.add_road(parent, Vector3(0, 0, 245), Vector3(16, 0.12, 10), [])

    # Academy West Compound (x = -125..-22, z = -125..-22 and 22..145)
    props_helper.add_road(parent, Vector3(-74, 0, -76), Vector3(96, 0.12, 100), [])
    props_helper.add_road(parent, Vector3(-74, 0, 84), Vector3(96, 0.12, 114), [])
    props_helper.add_solid_box(parent, Vector3(10, 4.2, 8), Vector3(-24, 2.1, -36), pbr.facade_glass)
    props_helper.add_box(parent, Vector3(10.8, 0.45, 8.8), Vector3(-24, 4.35, -36), pbr.concrete)
    var lbl := Label3D.new(); lbl.text = "APEXDRIVE ACADEMY"; lbl.font_size = 44; lbl.pixel_size = 0.015
    lbl.position = Vector3(-18.8, 3.6, -36); lbl.rotation_degrees = Vector3(0, 90, 0); lbl.modulate = Color(1.0, 0.85, 0.2); parent.add_child(lbl)

    # RTO 8-Figure Bike Track (two tangent 10m rings at x=-54, z=64 & z=84)
    for cz_r in [62.0, 82.0]:
        for a in range(0, 360, 15):
            var rad := deg_to_rad(float(a))
            for r_off in [8.2, 11.4]:
                props_helper.add_box(parent, Vector3(0.45, 0.02, 2.4), Vector3(-54.0 + cos(rad) * r_off, 0.13, cz_r + sin(rad) * r_off), pbr.line_white, Vector3(0, -float(a), 0))
    # Narrow Balance Plank (x = -86, z = 45..67, 0.65m wide, 0.42m high)
    props_helper.add_solid_box(parent, Vector3(0.68, 0.22, 4.0), Vector3(-86, 0.21, 45), bm.plank_mat, Vector3(-6.0, 0, 0))
    props_helper.add_solid_box(parent, Vector3(0.68, 0.42, 14.0), Vector3(-86, 0.22, 54), bm.plank_mat)
    props_helper.add_solid_box(parent, Vector3(0.68, 0.22, 4.0), Vector3(-86, 0.21, 63), bm.plank_mat, Vector3(6.0, 0, 0))

    # Physics-knockable Slalom Cones (RigidBody3D on layer 4!)
    for i in range(8):
        _add_rigid_cone(parent, Vector3(-38.0 + (-3.2 if i % 2 == 0 else 3.2), 0.54, 42.0 + i * 11.0), bm)
    # Parallel Parking Bay w/ 2 Parked Cars + Reverse S-Bend Lanes (at z = -76)
    for z_bay in [-56.0, -40.0]: props_helper.add_solid_box(parent, Vector3(2.0, 1.35, 4.3), Vector3(-36, 0.78, z_bay), bm.booth_mat)
    props_helper.add_box(parent, Vector3(3.0, 0.02, 7.0), Vector3(-36, 0.13, -48), pbr.line_yellow)
    for s_i in range(6):
        var sx: float = -66.0 + sin(float(s_i) * 0.8) * 6.5; var sz: float = -102.0 + float(s_i) * 10.0
        props_helper.add_box(parent, Vector3(0.25, 0.02, 9.5), Vector3(sx - 2.4, 0.13, sz), pbr.line_white)
        props_helper.add_box(parent, Vector3(0.25, 0.02, 9.5), Vector3(sx + 2.4, 0.13, sz), pbr.line_white)
    # Speed Bumps (tests real suspension bounce & bump audio!)
    props_helper.add_solid_box(parent, Vector3(9.0, 0.06, 0.42), Vector3(-5.5, 0.13, -26.0), bm.cone_mat)

static func _bridge_y(z: float) -> float:
    if z < 165.0: return 0.12 + 4.8 * (0.5 - 0.5 * cos(PI * clampf((z - 120.0) / 45.0, 0.0, 1.0)))
    if z <= 195.0: return 4.92
    return 0.12 + 4.8 * (0.5 + 0.5 * cos(PI * clampf((z - 195.0) / 45.0, 0.0, 1.0)))

static func _add_rigid_cone(parent: Node3D, pos: Vector3, bm) -> void:
    var rb := RigidBody3D.new(); rb.position = pos; rb.mass = 2.5; rb.collision_layer = 4; rb.collision_mask = 1 | 2 | 4
    var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 0.28; cy.height = 0.80; cs.shape = cy; rb.add_child(cs)
    var mi := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.07; cm.bottom_radius = 0.30; cm.height = 0.80
    cm.material = bm.cone_mat; mi.mesh = cm; mi.visibility_range_end = 110.0; rb.add_child(mi)
    var b := MeshInstance3D.new(); var bcm := CylinderMesh.new(); bcm.top_radius = 0.16; bcm.bottom_radius = 0.20; bcm.height = 0.16
    bcm.material = bm.cone_band_mat; b.mesh = bcm; b.position = Vector3(0, 0.06, 0); b.visibility_range_end = 110.0; rb.add_child(b)
    parent.add_child(rb)
