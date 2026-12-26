extends RefCounted

const AssetLoaderClass = preload("res://scripts/AssetLoader.gd")

static var _mats_ready: bool = false
static var _skins: Array = []
static var _shirts: Array = []
static var _pants: Array = []
static var _dark: StandardMaterial3D
static var _umb_mat: StandardMaterial3D

static func _init_mats() -> void:
    if _mats_ready: return
    _mats_ready = true
    for c in [Color(0.84, 0.66, 0.54), Color(0.74, 0.54, 0.40), Color(0.58, 0.40, 0.28), Color(0.42, 0.28, 0.20)]:
        _skins.append(_mk_mat(c, 0.68))
    for c in [Color(0.14, 0.36, 0.64), Color(0.72, 0.22, 0.18), Color(0.18, 0.50, 0.32), Color(0.82, 0.66, 0.22), Color(0.86, 0.86, 0.88), Color(0.24, 0.22, 0.34)]:
        _shirts.append(_mk_mat(c, 0.82))
    for c in [Color(0.12, 0.15, 0.22), Color(0.22, 0.20, 0.18), Color(0.10, 0.10, 0.12)]:
        _pants.append(_mk_mat(c, 0.88))
    _dark = _mk_mat(Color(0.08, 0.08, 0.10), 0.78)
    _umb_mat = _mk_mat(Color(0.16, 0.28, 0.48), 0.55)

static func _mk_mat(col: Color, rough: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = rough; return m

static func _box(p: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
    var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz; bm.material = mat
    mi.mesh = bm; mi.position = pos; mi.visibility_range_end = 115.0; mi.visibility_range_end_margin = 10.0
    p.add_child(mi); return mi

static func build_person(seed_i: int) -> Dictionary:
    _init_mats()
    var root := Node3D.new()
    var glb := AssetLoaderClass.instantiate_model("people", "pedestrian_%d" % (seed_i % 4), 115.0, false)
    if glb != null:
        root.add_child(glb)
        return {"root": root, "glb": glb, "arm_l": Node3D.new(), "arm_r": Node3D.new(), "leg_l": Node3D.new(), "leg_r": Node3D.new(), "head": Node3D.new(), "umb": Node3D.new()}
    var sk: Material = _skins[seed_i % _skins.size()]
    var sh: Material = _shirts[(seed_i * 3) % _shirts.size()]
    var pn: Material = _pants[(seed_i * 5) % _pants.size()]
    var torso := Node3D.new(); torso.position = Vector3(0, 0.92, 0); root.add_child(torso)
    _box(torso, Vector3(0.36, 0.52, 0.20), Vector3(0, 0.24, 0), sh)
    if seed_i % 3 == 0: _box(torso, Vector3(0.28, 0.34, 0.12), Vector3(0, 0.22, -0.15), _dark) # Backpack
    var head := Node3D.new(); head.position = Vector3(0, 0.56, 0); torso.add_child(head)
    var hm := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.115; sp.height = 0.24; sp.radial_segments = 8; sp.rings = 4
    hm.mesh = sp; hm.material_override = sk; hm.position = Vector3(0, 0.11, 0); hm.visibility_range_end = 115.0; head.add_child(hm)
    _box(head, Vector3(0.21, 0.08, 0.21), Vector3(0, 0.20, -0.01), _dark)
    var arm_l := Node3D.new(); arm_l.position = Vector3(0.23, 0.44, 0); torso.add_child(arm_l)
    _box(arm_l, Vector3(0.09, 0.38, 0.09), Vector3(0, -0.18, 0), sh); _box(arm_l, Vector3(0.08, 0.12, 0.08), Vector3(0, -0.40, 0), sk)
    var arm_r := Node3D.new(); arm_r.position = Vector3(-0.23, 0.44, 0); torso.add_child(arm_r)
    _box(arm_r, Vector3(0.09, 0.38, 0.09), Vector3(0, -0.18, 0), sh); _box(arm_r, Vector3(0.08, 0.12, 0.08), Vector3(0, -0.40, 0), sk)
    var umb := Node3D.new(); umb.position = Vector3(0, -0.40, 0.08); umb.visible = false; arm_r.add_child(umb)
    _box(umb, Vector3(0.02, 0.65, 0.02), Vector3(0, 0.32, 0), _dark)
    var uc := MeshInstance3D.new(); var ucm := CylinderMesh.new(); ucm.top_radius = 0.04; ucm.bottom_radius = 0.52; ucm.height = 0.18; ucm.radial_segments = 8
    uc.mesh = ucm; uc.material_override = _umb_mat; uc.position = Vector3(0, 0.66, 0); umb.add_child(uc)
    var leg_l := Node3D.new(); leg_l.position = Vector3(0.10, 0.88, 0); root.add_child(leg_l)
    _box(leg_l, Vector3(0.13, 0.78, 0.14), Vector3(0, -0.39, 0), pn); _box(leg_l, Vector3(0.13, 0.09, 0.22), Vector3(0, -0.82, 0.04), _dark)
    var leg_r := Node3D.new(); leg_r.position = Vector3(-0.10, 0.88, 0); root.add_child(leg_r)
    _box(leg_r, Vector3(0.13, 0.78, 0.14), Vector3(0, -0.39, 0), pn); _box(leg_r, Vector3(0.13, 0.09, 0.22), Vector3(0, -0.82, 0.04), _dark)
    return {"root": root, "torso": torso, "head": head, "arm_l": arm_l, "arm_r": arm_r, "leg_l": leg_l, "leg_r": leg_r, "umb": umb}
