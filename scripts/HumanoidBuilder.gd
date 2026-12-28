extends RefCounted

const AssetLoaderClass = preload("res://scripts/AssetLoader.gd")
const MeshBuilderClass = preload("res://scripts/MeshBuilder.gd")

static var _mats_ready: bool = false
static var _skins: Array = []; static var _shirts: Array = []; static var _pants: Array = []
static var _dark: StandardMaterial3D; static var _umb_mat: StandardMaterial3D; static var _shoe_sole: StandardMaterial3D
static var _torso_m: ArrayMesh

static func _init_mats() -> void:
    if _mats_ready: return
    _mats_ready = true
    _torso_m = MeshBuilderClass.build_torso_mesh(0.20, 0.145, 0.50)
    for c in [Color(0.84, 0.66, 0.54), Color(0.74, 0.54, 0.40), Color(0.58, 0.40, 0.28), Color(0.42, 0.28, 0.20)]:
        _skins.append(_mk_mat(c, 0.68))
    for c in [Color(0.14, 0.36, 0.64), Color(0.72, 0.22, 0.18), Color(0.18, 0.50, 0.32), Color(0.82, 0.66, 0.22), Color(0.86, 0.86, 0.88), Color(0.24, 0.22, 0.34)]:
        _shirts.append(_mk_mat(c, 0.82))
    for c in [Color(0.12, 0.15, 0.22), Color(0.22, 0.20, 0.18), Color(0.10, 0.10, 0.12)]:
        _pants.append(_mk_mat(c, 0.88))
    _dark = _mk_mat(Color(0.08, 0.08, 0.10), 0.78); _umb_mat = _mk_mat(Color(0.16, 0.28, 0.48), 0.55)
    _shoe_sole = _mk_mat(Color(0.92, 0.92, 0.94), 0.75)

static func _mk_mat(col: Color, rough: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = rough; return m

static func _cap(p: Node3D, r: float, h: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new(); var cm := CapsuleMesh.new(); cm.radius = r; cm.height = h; cm.radial_segments = 8; cm.rings = 2
    mi.mesh = cm; mi.material_override = mat; mi.position = pos; mi.rotation_degrees = rot
    mi.visibility_range_end = 115.0; mi.visibility_range_end_margin = 10.0; p.add_child(mi); return mi

static func build_person(seed_i: int) -> Dictionary:
    _init_mats()
    var root := Node3D.new()
    var glb := AssetLoaderClass.instantiate_model("people", "pedestrian_%d" % (seed_i % 4), 115.0, false)
    if glb != null:
        root.add_child(glb)
        return {"root": root, "glb": glb, "arm_l": Node3D.new(), "arm_r": Node3D.new(), "leg_l": Node3D.new(), "leg_r": Node3D.new(), "head": Node3D.new(), "umb": Node3D.new()}
    var sk: Material = _skins[seed_i % _skins.size()]; var sh: Material = _shirts[(seed_i * 3) % _shirts.size()]; var pn: Material = _pants[(seed_i * 5) % _pants.size()]
    var torso := Node3D.new(); torso.position = Vector3(0, 0.90, 0); root.add_child(torso)
    var tm := MeshInstance3D.new(); tm.mesh = _torso_m; tm.material_override = sh; tm.visibility_range_end = 115.0; torso.add_child(tm)
    _cap(torso, 0.048, 0.14, Vector3(0, 0.52, 0), sk) # Neck
    if seed_i % 3 == 0: _cap(torso, 0.11, 0.30, Vector3(0, 0.28, -0.14), _dark) # Rounded backpack
    var head := Node3D.new(); head.position = Vector3(0, 0.58, 0); torso.add_child(head)
    var hm := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.105; sp.height = 0.23; sp.radial_segments = 10; sp.rings = 5
    hm.mesh = sp; hm.material_override = sk; hm.position = Vector3(0, 0.11, 0); hm.visibility_range_end = 115.0; head.add_child(hm)
    _cap(head, 0.098, 0.16, Vector3(0, 0.16, -0.02), _dark, Vector3(72, 0, 0))
    var arm_l := Node3D.new(); arm_l.position = Vector3(0.21, 0.43, 0); torso.add_child(arm_l)
    _cap(arm_l, 0.048, 0.26, Vector3(0, -0.11, 0), sh); _cap(arm_l, 0.038, 0.26, Vector3(0, -0.32, 0), sk)
    var arm_r := Node3D.new(); arm_r.position = Vector3(-0.21, 0.43, 0); torso.add_child(arm_r)
    _cap(arm_r, 0.048, 0.26, Vector3(0, -0.11, 0), sh); _cap(arm_r, 0.038, 0.26, Vector3(0, -0.32, 0), sk)
    var umb := Node3D.new(); umb.position = Vector3(0, -0.40, 0.08); umb.visible = false; arm_r.add_child(umb)
    _cap(umb, 0.012, 0.65, Vector3(0, 0.32, 0), _dark)
    var uc := MeshInstance3D.new(); var ucm := CylinderMesh.new(); ucm.top_radius = 0.04; ucm.bottom_radius = 0.52; ucm.height = 0.18; ucm.radial_segments = 10
    uc.mesh = ucm; uc.material_override = _umb_mat; uc.position = Vector3(0, 0.66, 0); umb.add_child(uc)
    var leg_l := Node3D.new(); leg_l.position = Vector3(0.095, 0.88, 0); root.add_child(leg_l)
    _cap(leg_l, 0.068, 0.42, Vector3(0, -0.19, 0), pn); _cap(leg_l, 0.055, 0.42, Vector3(0, -0.58, 0), pn)
    _cap(leg_l, 0.050, 0.22, Vector3(0, -0.82, 0.04), _shoe_sole, Vector3(90, 0, 0))
    var leg_r := Node3D.new(); leg_r.position = Vector3(-0.095, 0.88, 0); root.add_child(leg_r)
    _cap(leg_r, 0.068, 0.42, Vector3(0, -0.19, 0), pn); _cap(leg_r, 0.055, 0.42, Vector3(0, -0.58, 0), pn)
    _cap(leg_r, 0.050, 0.22, Vector3(0, -0.82, 0.04), _shoe_sole, Vector3(90, 0, 0))
    var eye_m := StandardMaterial3D.new(); eye_m.albedo_color = Color(0.05, 0.04, 0.04)
    for sx in [-1.0, 1.0]:
        _cap(head, 0.014, 0.028, Vector3(sx * 0.035, 0.125, 0.096), eye_m)
        _cap(head, 0.022, 0.05, Vector3(sx * 0.104, 0.11, 0), sk)
        _cap(head, 0.008, 0.045, Vector3(sx * 0.036, 0.15, 0.098), _dark, Vector3(0, 0, 90))
    _cap(head, 0.017, 0.055, Vector3(0, 0.095, 0.103), sk, Vector3(-15, 0, 0))
    _cap(head, 0.008, 0.05, Vector3(0, 0.055, 0.094), eye_m, Vector3(0, 0, 90))
    _cap(head, 0.112, 0.224, Vector3(0, 0.155, -0.022), _dark)
    _cap(torso, 0.07, 0.46, Vector3(0, 0.42, 0), sh, Vector3(0, 0, 90))
    _cap(root, 0.1, 0.34, Vector3(0, 0.91, 0), pn, Vector3(0, 0, 90))
    for arm in [arm_l, arm_r]:
        _cap(arm, 0.038, 0.11, Vector3(0, -0.49, 0.008), sk); _cap(arm, 0.014, 0.06, Vector3(0, -0.47, 0.045), sk, Vector3(40, 0, 0))
    return {"root": root, "torso": torso, "head": head, "arm_l": arm_l, "arm_r": arm_r, "leg_l": leg_l, "leg_r": leg_r, "umb": umb}
