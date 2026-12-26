extends RefCounted

const MeshBuilderClass = preload("res://scripts/MeshBuilder.gd")

static func build(parent: Node3D, cx: int, cz: int, pbr, bm, props_helper) -> void:
    var ox: float = float(cx) * 500.0; var oz: float = float(cz) * 500.0
    # Build smooth heightfield hill terrain around perimeter while keeping entry strips flush at y=0.0
    var rows: Array = []
    for iz in 17:
        var r: Array = []
        var lz: float = -250.0 + float(iz) * 31.25
        for ix in 17:
            var lx: float = -250.0 + float(ix) * 31.25
            var edge_f: float = clampf(1.0 - maxf(absf(lx), absf(lz)) / 245.0, 0.0, 1.0)
            var h: float = edge_f * (8.0 + 7.0 * sin(lx * 0.018 + cz) * cos(lz * 0.018 + cx))
            if absf(lx) < 28.0 or absf(lz) < 28.0: h = 0.0 # Keep road corridor smooth!
            r.append(Vector3(ox + lx, maxf(0.0, h), oz + lz))
        rows.append(r)
    var tmesh: ArrayMesh = MeshBuilderClass.loft_grid(rows, false)
    var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var col := ConcavePolygonShape3D.new()
    col.set_faces(tmesh.get_faces()); cs.shape = col; sb.add_child(cs)
    var mi := MeshInstance3D.new(); mi.mesh = tmesh; mi.material_override = pbr.grass; sb.add_child(mi); parent.add_child(sb)

    # Winding Dirt/Mud Off-Road Village Road + W-Beam Guardrails
    var r_rows: Array = []
    for i in 26:
        var t: float = float(i) / 25.0
        var lz: float = lerpf(-250.0, 250.0, t)
        var lx: float = sin(t * TAU) * 42.0 * sin(t * PI)
        var ly: float = 0.12 + 4.5 * sin(t * PI) * sin(t * PI)
        r_rows.append([Vector3(ox + lx + 5.5, ly, oz + lz), Vector3(ox + lx, ly, oz + lz), Vector3(ox + lx - 5.5, ly, oz + lz)])
    var rmesh: ArrayMesh = MeshBuilderClass.loft_grid(r_rows, false)
    var rsb := StaticBody3D.new(); var rcs := CollisionShape3D.new(); var rcol := ConcavePolygonShape3D.new()
    rcol.set_faces(rmesh.get_faces()); rcs.shape = rcol; rsb.add_child(rcs)
    var rmi := MeshInstance3D.new(); rmi.mesh = rmesh
    rmi.material_override = bm.mud_mat if ((cx + cz) % 2 == 0) else bm.dirt_mat
    rsb.add_child(rmi); parent.add_child(rsb)

    # Rustic Village Stone Houses & Wooden Fences along off-road corridor
    for k in range(-3, 4):
        if k == 0: continue
        var hx: float = ox + (28.0 if k % 2 == 0 else -28.0); var hz: float = oz + float(k) * 58.0
        props_helper.add_solid_box(parent, Vector3(7.5, 4.2, 6.5), Vector3(hx, 2.1, hz), bm.stone_mat)
        props_helper.add_box(parent, Vector3(8.2, 0.45, 7.2), Vector3(hx, 4.4, hz), bm.cone_mat)
        props_helper.add_solid_box(parent, Vector3(0.25, 1.1, 10.0), Vector3(hx - signf(hx - ox) * 5.0, 0.55, hz), pbr.wood)
    props_helper.scatter_trees_and_lamps(parent, ox, oz, -220.0, 220.0, false)
