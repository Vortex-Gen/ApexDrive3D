extends RefCounted

static func build(parent: Node3D, cx: int, cz: int, pbr, bm, props_helper, hooks: Dictionary) -> void:
    var ox: float = float(cx) * 500.0; var oz: float = float(cz) * 500.0
    props_helper.add_road(parent, Vector3(ox, 0, oz), Vector3(32, 0.12, 500), [[-250.0, 250.0, [-1, 1]]])
    # Leave 18m open merge zone at z=250..268 so flyover exit never hits median wall!
    var med_z: float = oz + 24.0 if (cx == 0 and cz == 1) else oz
    var med_len: float = 452.0 if (cx == 0 and cz == 1) else 500.0
    props_helper.add_solid_box(parent, Vector3(0.75, 0.85, med_len), Vector3(ox, 0.45, med_z), pbr.concrete)
    for gx in [ox - 16.3, ox + 16.3]:
        props_helper.add_solid_box(parent, Vector3(0.30, 0.72, 500), Vector3(gx, 0.44, oz), bm.metal_mat)
    var cmm := MultiMesh.new(); cmm.transform_format = MultiMesh.TRANSFORM_3D
    var cm := BoxMesh.new(); cm.size = Vector3(0.14, 0.03, 0.14); cmm.mesh = cm; cmm.instance_count = 60
    for i in 30:
        cmm.set_instance_transform(i * 2, Transform3D(Basis(), Vector3(ox - 5.2, 0.135, oz - 240.0 + float(i) * 16.0)))
        cmm.set_instance_transform(i * 2 + 1, Transform3D(Basis(), Vector3(ox + 5.2, 0.135, oz - 240.0 + float(i) * 16.0)))
    var cmmi := MultiMeshInstance3D.new(); cmmi.multimesh = cmm; cmmi.material_override = bm.cat_eye_mat; parent.add_child(cmmi)
    for gx in [ox - 16.5, ox + 16.5]: props_helper.add_solid_box(parent, Vector3(0.5, 7.2, 0.5), Vector3(gx, 3.6, oz - 120.0), pbr.concrete)
    props_helper.add_box(parent, Vector3(34.0, 0.6, 0.6), Vector3(ox, 7.0, oz - 120.0), pbr.concrete)
    var gsign := Label3D.new(); gsign.text = "EXPRESSWAY  80 KMH  |  GHATS <-> VILLAGE"; gsign.font_size = 48; gsign.pixel_size = 0.02
    gsign.position = Vector3(ox, 7.0, oz - 120.6); gsign.rotation_degrees = Vector3(0, 180, 0); gsign.modulate = Color(0.25, 0.95, 0.55); parent.add_child(gsign)
    for bz in [oz - 180.0, oz + 140.0]:
        props_helper.add_solid_box(parent, Vector3(0.5, 7.0, 0.5), Vector3(ox + 20.0, 3.5, bz), bm.metal_mat)
        props_helper.add_box(parent, Vector3(0.25, 4.2, 8.8), Vector3(ox + 20.0, 6.2, bz), bm.billboard_mat, Vector3(0, -18, 0))
    props_helper.add_solid_box(parent, Vector3(0.35, 5.2, 0.35), Vector3(ox + 16.8, 2.6, oz - 40.0), bm.metal_mat)
    props_helper.add_box(parent, Vector3(0.6, 0.45, 0.45), Vector3(ox + 16.4, 5.0, oz - 40.0), bm.booth_mat)
    hooks["speed_cams"].append(Vector3(ox, 0.12, oz - 40.0))
    if cx == 0 and cz == 1:
        var tz: float = oz + 60.0
        props_helper.add_box(parent, Vector3(36.0, 1.2, 10.0), Vector3(ox, 5.8, tz), bm.booth_mat)
        for tx in [-12.0, -4.0, 4.0, 12.0]: props_helper.add_solid_box(parent, Vector3(1.6, 4.8, 6.0), Vector3(ox + tx, 2.4, tz), pbr.concrete)
        for bx in [-8.0, 8.0]:
            var piv := Node3D.new(); piv.position = Vector3(ox + bx - 2.2, 1.2, tz - 3.2); parent.add_child(piv)
            props_helper.add_box(piv, Vector3(4.6, 0.12, 0.12), Vector3(2.3, 0, 0), bm.cone_mat)
            hooks["toll_gates"].append({"piv": piv, "pos": Vector3(ox + bx, 0.12, tz)})
        var tlbl := Label3D.new(); tlbl.text = "APEX TOLL PLAZA"; tlbl.font_size = 52; tlbl.pixel_size = 0.022
        tlbl.position = Vector3(ox, 5.8, tz - 5.2); tlbl.rotation_degrees = Vector3(0, 180, 0); tlbl.modulate = Color(1.0, 0.85, 0.25); parent.add_child(tlbl)
    props_helper.scatter_trees_and_lamps(parent, ox, oz, -230.0, 230.0, false)
