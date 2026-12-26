extends RefCounted

static func build(parent: Node3D, cx: int, cz: int, pbr, bm, props_helper, hooks: Dictionary) -> void:
    var ox: float = float(cx) * 500.0; var oz: float = float(cz) * 500.0
    props_helper.add_road(parent, Vector3(ox, 0, oz), Vector3(22, 0.12, 500), [[-250.0, -14.0, [-1, 1]], [14.0, 250.0, [-1, 1]]])
    props_helper.add_road(parent, Vector3(ox - 137, 0, oz), Vector3(18, 0.12, 252), [], Vector3(0, 90, 0))
    props_helper.add_road(parent, Vector3(ox + 137, 0, oz), Vector3(18, 0.12, 252), [], Vector3(0, 90, 0))

    var shops := ["APEX CAFE", "CITY PHARMACY", "TURBO BAKERY", "TECH MART"]
    var rng := RandomNumberGenerator.new(); rng.seed = cx * 73 + cz * 139 + 55
    var fmats := [pbr.facade_stucco, pbr.facade_brick, pbr.facade_glass]
    for i in range(14):
        var sd: float = -1.0 if i % 2 == 0 else 1.0
        var bz: float = oz - 220.0 + float(i) * 32.0
        if absf(bz - oz) < 28.0: continue
        var bx: float = ox + sd * rng.randf_range(34.0, 68.0)
        if cx == 0 and cz == -1 and i in [4, 5, 6]: continue # Space for Petrol Pump & Garage!
        var h: float = rng.randf_range(14.0, 36.0); var w: float = rng.randf_range(13.0, 20.0); var d: float = rng.randf_range(13.0, 20.0)
        props_helper.add_solid_box(parent, Vector3(w, h, d), Vector3(bx, h * 0.5, bz), fmats[i % fmats.size()])
        props_helper.add_box(parent, Vector3(w + 0.6, 0.5, d + 0.6), Vector3(bx, h + 0.25, bz), pbr.concrete)
        props_helper.add_box(parent, Vector3(1.8, 0.2, d * 0.7), Vector3(bx - sd * (w * 0.5 + 0.9), 3.4, bz), bm.booth_mat)
        if i % 3 == 0:
            var sl := Label3D.new(); sl.text = shops[i % shops.size()]; sl.font_size = 38; sl.pixel_size = 0.014
            sl.position = Vector3(bx - sd * (w * 0.5 + 0.2), 4.1, bz); sl.rotation_degrees = Vector3(0, -sd * 90.0, 0)
            sl.modulate = Color(1.0, 0.88, 0.45); parent.add_child(sl)

    # Parked Roadside Cars along Sidewalk
    var p_cols := [Color(0.7, 0.72, 0.76), Color(0.18, 0.34, 0.55), Color(0.55, 0.14, 0.16)]
    for pz in [-180.0, -90.0, 65.0, 155.0]:
        var pm := StandardMaterial3D.new(); pm.albedo_color = p_cols[int(abs(pz)) % p_cols.size()]; pm.metallic = 0.6; pm.roughness = 0.3
        props_helper.add_solid_box(parent, Vector3(1.85, 1.32, 4.2), Vector3(ox - 9.4, 0.76, oz + pz), pm)

    # Petrol Pump, Garage & Glass Showroom in Metro City Core (0, -1)
    if cx == 0 and cz == -1:
        _build_petrol_and_showroom(parent, ox, oz, pbr, bm, props_helper, hooks)
    props_helper.scatter_trees_and_lamps(parent, ox, oz, -230.0, 230.0, true)

static func _build_petrol_and_showroom(parent: Node3D, ox: float, oz: float, pbr, bm, ph, hooks: Dictionary) -> void:
    # Petrol Station at x = -28, z = oz - 60
    var px: float = ox - 28.0; var pz: float = oz - 60.0
    ph.add_road(parent, Vector3(px, 0, pz), Vector3(24, 0.12, 30), [])
    ph.add_box(parent, Vector3(18, 0.55, 20), Vector3(px, 5.2, pz), bm.booth_mat)
    for dx in [-6.5, 6.5]:
        for dz in [-6.5, 6.5]: ph.add_solid_box(parent, Vector3(0.45, 5.0, 0.45), Vector3(px + dx, 2.5, pz + dz), pbr.concrete)
    for dz in [-3.5, 3.5]: ph.add_solid_box(parent, Vector3(1.1, 1.6, 0.7), Vector3(px, 0.9, pz + dz), bm.cone_mat)
    var fl := Label3D.new(); fl.text = "APEX FUEL STATION\nPARK HERE TO REFUEL"; fl.font_size = 36; fl.pixel_size = 0.015
    fl.position = Vector3(px + 9.2, 5.2, pz); fl.rotation_degrees = Vector3(0, 90, 0); fl.modulate = Color(0.25, 1.0, 0.55); parent.add_child(fl)
    hooks["fuel_pads"].append(Vector3(px, 0.12, pz))

    # Glass Showroom + Rotating Display Car at x = +32, z = oz - 60
    var sx: float = ox + 32.0
    ph.add_solid_box(parent, Vector3(20, 6.5, 22), Vector3(sx, 3.25, pz), pbr.facade_glass)
    var plat := Node3D.new(); plat.position = Vector3(sx - 13.0, 0.35, pz); parent.add_child(plat)
    ph.add_box(plat, Vector3(5.2, 0.35, 5.2), Vector3.ZERO, bm.metal_mat)
    ph.add_box(plat, Vector3(1.85, 0.75, 4.2), Vector3(0, 0.65, 0), pbr.car_paint)
    var slbl := Label3D.new(); slbl.text = "APEX SHOWROOM & GARAGE"; slbl.font_size = 40; slbl.pixel_size = 0.015
    slbl.position = Vector3(sx - 10.2, 6.0, pz); slbl.rotation_degrees = Vector3(0, -90, 0); slbl.modulate = Color(0.35, 0.88, 1.0); parent.add_child(slbl)
    hooks["showrooms"].append(plat)
