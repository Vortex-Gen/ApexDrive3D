extends Node3D

var asphalt_mat: StandardMaterial3D
var grass_mat: StandardMaterial3D
var line_mat: StandardMaterial3D

func _ready() -> void:
    _make_materials()
    _build_terrain()
    _build_highways()
    _build_flyover()
    _build_academy_zone()
    _build_city_props()

func _make_materials() -> void:
    var img := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
    var rng := RandomNumberGenerator.new()
    rng.seed = 42
    for y in 128:
        for x in 128:
            var n := rng.randf_range(-0.025, 0.025)
            img.set_pixel(x, y, Color(0.14 + n, 0.145 + n, 0.16 + n, 1.0))
    asphalt_mat = StandardMaterial3D.new()
    asphalt_mat.albedo_texture = ImageTexture.create_from_image(img)
    asphalt_mat.uv1_scale = Vector3(1, 20, 1)
    asphalt_mat.roughness = 0.85

    var gimg := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
    for y in 128:
        for x in 128:
            var n := rng.randf_range(-0.03, 0.03)
            gimg.set_pixel(x, y, Color(0.16 + n, 0.34 + n, 0.15 + n, 1.0))
    grass_mat = StandardMaterial3D.new()
    grass_mat.albedo_texture = ImageTexture.create_from_image(gimg)
    grass_mat.uv1_scale = Vector3(140, 140, 1)
    grass_mat.roughness = 0.95

    line_mat = StandardMaterial3D.new()
    line_mat.albedo_color = Color(0.95, 0.82, 0.18)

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
    pm.material = grass_mat
    mi.mesh = pm
    sb.add_child(mi)
    add_child(sb)

func _add_road_strip(pos: Vector3, size: Vector3, rot_deg: Vector3 = Vector3.ZERO, add_lines: bool = true) -> void:
    var sb := StaticBody3D.new()
    sb.position = pos
    sb.rotation_degrees = rot_deg

    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = size
    cs.shape = bs
    sb.add_child(cs)

    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    bm.material = asphalt_mat
    mi.mesh = bm
    sb.add_child(mi)

    if add_lines:
        var dashes := int(size.z / 16.0)
        for i in range(dashes):
            var d := MeshInstance3D.new()
            var db := BoxMesh.new()
            db.size = Vector3(0.32, 0.03, 6.0)
            db.material = line_mat
            d.mesh = db
            d.position = Vector3(0, size.y * 0.5 + 0.01, -size.z * 0.5 + 8.0 + i * 16.0)
            sb.add_child(d)
    add_child(sb)

func _build_highways() -> void:
    # Central 4-Lane Boulevard (1000m long!)
    _add_road_strip(Vector3(0, 0.02, 0), Vector3(22, 0.12, 1020))
    # Outer 1000m x 1000m Express Highway Loop
    _add_road_strip(Vector3(-480, 0.02, 0), Vector3(22, 0.12, 982))
    _add_road_strip(Vector3(480, 0.02, 0), Vector3(22, 0.12, 982))
    _add_road_strip(Vector3(0, 0.03, 480), Vector3(22, 0.12, 982), Vector3(0, 90, 0))
    _add_road_strip(Vector3(0, 0.03, -480), Vector3(22, 0.12, 982), Vector3(0, 90, 0))
    # Cross East-West Avenue
    _add_road_strip(Vector3(0, 0.025, 0), Vector3(18, 0.12, 960), Vector3(0, 90, 0))

func _build_flyover() -> void:
    # Smooth 7-deg Flyover Bridge for Hill-Hold & Jump Testing (at z = 140..300)
    _add_road_strip(Vector3(0, 2.35, 160), Vector3(14, 0.4, 42), Vector3(-6.8, 0, 0), false)
    _add_road_strip(Vector3(0, 4.7, 220), Vector3(14, 0.4, 82), Vector3.ZERO, true)
    _add_road_strip(Vector3(0, 2.35, 280), Vector3(14, 0.4, 42), Vector3(6.8, 0, 0), false)

func _add_cone(pos: Vector3) -> void:
    var sb := StaticBody3D.new()
    sb.position = pos
    var cs := CollisionShape3D.new()
    var cy := CylinderShape3D.new()
    cy.radius = 0.35
    cy.height = 0.85
    cs.shape = cy
    sb.add_child(cs)
    var mi := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = 0.08
    cm.bottom_radius = 0.34
    cm.height = 0.85
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(1.0, 0.36, 0.04)
    cm.material = mat
    mi.mesh = cm
    sb.add_child(mi)
    add_child(sb)

func _build_academy_zone() -> void:
    # Academy Tarmac Pad next to spawn
    _add_road_strip(Vector3(-42, 0.02, 20), Vector3(54, 0.1, 130), Vector3.ZERO, false)
    # Slalom Cones
    for i in range(9):
        _add_cone(Vector3(-42 + (-3.5 if i % 2 == 0 else 3.5), 0.43, -30 + i * 12))
    # Parallel Parking Bay
    var bay_mat := StandardMaterial3D.new()
    bay_mat.albedo_color = Color(0.1, 0.9, 0.5)
    for z_off in [-4.5, 4.5]:
        var bar := MeshInstance3D.new()
        var bm := BoxMesh.new()
        bm.size = Vector3(3.2, 0.04, 0.22)
        bm.material = bay_mat
        bar.mesh = bm
        bar.position = Vector3(-22, 0.09, 25 + z_off)
        add_child(bar)
    for cx in [-23.6, -20.4]:
        _add_cone(Vector3(cx, 0.43, 20.5))
        _add_cone(Vector3(cx, 0.43, 29.5))

func _build_city_props() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 101
    var bldg_colors := [Color(0.26, 0.30, 0.38), Color(0.35, 0.32, 0.30), Color(0.22, 0.28, 0.36), Color(0.38, 0.38, 0.42)]
    for i in range(44):
        var side := -1.0 if i % 2 == 0 else 1.0
        var bx := side * rng.randf_range(34.0, 95.0)
        var bz := -400.0 + i * 19.0
        if abs(bx) < 75.0 and bz > -55.0 and bz < 95.0:
            continue
        var h := rng.randf_range(12.0, 42.0)
        var w := rng.randf_range(12.0, 22.0)
        var d := rng.randf_range(12.0, 22.0)
        var sb := StaticBody3D.new()
        sb.position = Vector3(bx, h * 0.5, bz)
        var cs := CollisionShape3D.new()
        var bs := BoxShape3D.new()
        bs.size = Vector3(w, h, d)
        cs.shape = bs
        sb.add_child(cs)
        var mi := MeshInstance3D.new()
        var bm := BoxMesh.new()
        bm.size = Vector3(w, h, d)
        var mat := StandardMaterial3D.new()
        mat.albedo_color = bldg_colors[i % bldg_colors.size()]
        bm.material = mat
        mi.mesh = bm
        sb.add_child(mi)
        add_child(sb)

    var tree_mat := StandardMaterial3D.new()
    tree_mat.albedo_color = Color(0.10, 0.42, 0.14)
    var trunk_mat := StandardMaterial3D.new()
    trunk_mat.albedo_color = Color(0.36, 0.22, 0.12)
    for i in range(-360, 380, 40):
        for sx in [-14.0, 14.0]:
            var tr := MeshInstance3D.new()
            var tm := CylinderMesh.new()
            tm.top_radius = 0.22
            tm.bottom_radius = 0.30
            tm.height = 3.2
            tm.material = trunk_mat
            tr.mesh = tm
            tr.position = Vector3(sx, 1.6, i)
            add_child(tr)
            var lf := MeshInstance3D.new()
            var lm := SphereMesh.new()
            lm.radius = 1.9
            lm.material = tree_mat
            lf.mesh = lm
            lf.position = Vector3(sx, 4.0, i)
            add_child(lf)
