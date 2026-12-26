extends MeshInstance3D

const MAX_SEGS := 180
var segs: Array = []
var head_idx: int = 0
var im_mesh: ImmediateMesh
var _last_pos: Array = [Vector3.ZERO, Vector3.ZERO]

func _ready() -> void:
    im_mesh = ImmediateMesh.new(); mesh = im_mesh
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var m := StandardMaterial3D.new()
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.vertex_color_use_as_albedo = true
    material_override = m

func add_skid(slot: int, pos: Vector3, right_vec: Vector3, alpha: float) -> void:
    if _last_pos[slot] == Vector3.ZERO or _last_pos[slot].distance_to(pos) > 2.2:
        _last_pos[slot] = pos; return
    var p0: Vector3 = _last_pos[slot]; var p1: Vector3 = pos; _last_pos[slot] = pos
    if p0.distance_to(p1) < 0.25: return
    var hw: Vector3 = right_vec * 0.14
    var seg := [p0 - hw, p0 + hw, p1 + hw, p1 - hw, clampf(alpha * 0.55, 0.08, 0.55)]
    if segs.size() < MAX_SEGS: segs.append(seg)
    else: segs[head_idx] = seg; head_idx = (head_idx + 1) % MAX_SEGS
    _rebuild()

func clear_trail(slot: int) -> void: _last_pos[slot] = Vector3.ZERO

func _rebuild() -> void:
    im_mesh.clear_surfaces()
    if segs.is_empty(): return
    im_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
    for s in segs:
        var c := Color(0.05, 0.05, 0.06, float(s[4]))
        im_mesh.surface_set_color(c); im_mesh.surface_add_vertex(s[0])
        im_mesh.surface_set_color(c); im_mesh.surface_add_vertex(s[1])
        im_mesh.surface_set_color(c); im_mesh.surface_add_vertex(s[2])
        im_mesh.surface_set_color(c); im_mesh.surface_add_vertex(s[0])
        im_mesh.surface_set_color(c); im_mesh.surface_add_vertex(s[2])
        im_mesh.surface_set_color(c); im_mesh.surface_add_vertex(s[3])
    im_mesh.surface_end()
