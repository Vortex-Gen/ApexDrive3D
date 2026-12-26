extends RefCounted

const MODEL_ROOT := "res://assets/models/"
static var _catalog: Dictionary = {}
static var _scanned: bool = false

static func scan_catalog() -> void:
    if _scanned: return
    _scanned = true
    for cat in ["cars", "bikes", "people", "traffic", "buildings", "trees", "props"]:
        _catalog[cat] = {}
        var dir := DirAccess.open(MODEL_ROOT + cat)
        if dir == null: continue
        dir.list_dir_begin()
        var fn: String = dir.get_next()
        while fn != "":
            if not dir.current_is_dir() and (fn.ends_with(".glb") or fn.ends_with(".gltf") or fn.ends_with(".tscn")):
                _catalog[cat][fn.get_basename().to_lower()] = MODEL_ROOT + cat + "/" + fn
            fn = dir.get_next()

static func has_model(category: String, key: String) -> bool:
    scan_catalog()
    return _catalog.get(category, {}).has(key.to_lower())

static func instantiate_model(category: String, key: String, vis_end: float = 160.0, add_col: bool = false) -> Node3D:
    scan_catalog()
    var path: String = _catalog.get(category, {}).get(key.to_lower(), "")
    if path == "" or not ResourceLoader.exists(path): return null
    var res := ResourceLoader.load(path)
    if res is PackedScene:
        var inst := (res as PackedScene).instantiate() as Node3D
        if inst:
            _apply_lod_recursive(inst, vis_end, add_col)
        return inst
    return null

static func _apply_lod_recursive(node: Node, vis_end: float, add_col: bool) -> void:
    if node is MeshInstance3D:
        var mi := node as MeshInstance3D
        mi.visibility_range_end = vis_end
        mi.visibility_range_end_margin = 12.0
        mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
        if add_col and mi.mesh != null:
            var sb := StaticBody3D.new()
            var cs := CollisionShape3D.new()
            cs.shape = mi.mesh.create_convex_shape()
            sb.add_child(cs)
            mi.add_child(sb)
    for ch in node.get_children():
        _apply_lod_recursive(ch, vis_end, add_col)
