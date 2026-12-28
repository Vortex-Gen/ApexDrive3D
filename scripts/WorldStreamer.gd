extends Node3D

const BiomeMatsClass = preload("res://scripts/BiomeMats.gd")
const AcademyClass = preload("res://scripts/BiomeAcademy.gd")
const CityClass = preload("res://scripts/BiomeCity.gd")
const HighwayClass = preload("res://scripts/BiomeHighway.gd")
const GhatsClass = preload("res://scripts/BiomeGhats.gd")

var pbr; var bm; var chunks: Dictionary = {}; var build_queue: Array[Vector2i] = []
var unload_queue: Array[Vector2i] = []; var last_c := Vector2i(999, 999); var _cam_cd: float = 0.0
var _build_cd: float = 0.0; var _box_cache: Dictionary = {}
var _dash_mesh: BoxMesh; var _trunk_mesh: CylinderMesh; var _leaf_mesh: QuadMesh
var _pole_mesh: CylinderMesh; var _head_mesh: BoxMesh; var _pool_mesh: PlaneMesh
var hooks := {"fuel_pads": [], "speed_cams": [], "toll_gates": [], "showrooms": []}
var _horizon_ring: Node3D

func _ready() -> void:
	bm = BiomeMatsClass.new(pbr); _init_caches(); _build_horizon_ring()
	_build_chunk(Vector2i(0, 0)); _build_chunk(Vector2i(0, -1))
	last_c = Vector2i(0, 0); _refresh_needed(last_c, Vector3(-4.8, 0.0, -90.0))

func _init_caches() -> void:
	_dash_mesh = BoxMesh.new(); _dash_mesh.size = Vector3(0.28, 0.02, 5.5)
	_trunk_mesh = CylinderMesh.new(); _trunk_mesh.top_radius = 0.14; _trunk_mesh.bottom_radius = 0.28; _trunk_mesh.height = 3.4
	_leaf_mesh = QuadMesh.new(); _leaf_mesh.size = Vector2(1.4, 1.4)
	_pole_mesh = CylinderMesh.new(); _pole_mesh.top_radius = 0.08; _pole_mesh.bottom_radius = 0.14; _pole_mesh.height = 6.4
	_head_mesh = BoxMesh.new(); _head_mesh.size = Vector3(0.65, 0.14, 0.32)
	_pool_mesh = PlaneMesh.new(); _pool_mesh.size = Vector2(7.0, 7.0)

func _get_box(sz: Vector3, mat: Material) -> BoxMesh:
	var mid: int = mat.get_instance_id() if mat != null else 0
	var key: String = "%d_%d_%d_%d" % [roundi(sz.x * 100.0), roundi(sz.y * 100.0), roundi(sz.z * 100.0), mid]
	if not _box_cache.has(key):
		var b := BoxMesh.new(); b.size = sz; b.material = mat; _box_cache[key] = b
	return _box_cache[key]

func _build_horizon_ring() -> void:
	_horizon_ring = Node3D.new(); add_child(_horizon_ring)
	var hm := StandardMaterial3D.new(); hm.albedo_color = Color(0.24, 0.31, 0.38); hm.roughness = 0.95
	for i in 24:
		var a: float = float(i) * TAU / 24.0; var r: float = 680.0
		var w: float = 195.0 + float(i % 3) * 40.0; var h: float = 55.0 + float((i * 7) % 5) * 18.0
		add_box(_horizon_ring, Vector3(w, h, 36.0), Vector3(sin(a) * r, h * 0.42, cos(a) * r), hm, Vector3(0, rad_to_deg(a), 0))

func get_biome_name(pos: Vector3) -> String:
	var c := Vector2i(floori((pos.x + 250.0) / 500.0), floori((pos.z + 250.0) / 500.0))
	if c == Vector2i(0, 0): return "ACADEMY HUB"
	if c.y <= 0 and abs(c.x) <= 1: return "METRO CITY"
	if c.x == 0 and c.y >= 1: return "EXPRESS HIGHWAY"
	return "HILL GHATS & VILLAGE"

func get_surface_grip(pos: Vector3, wetness: float) -> float:
	var c := Vector2i(floori((pos.x + 250.0) / 500.0), floori((pos.z + 250.0) / 500.0))
	var grip: float = 1.0 - wetness * 0.22
	if c != Vector2i(0, 0) and not (c.y <= 0 and abs(c.x) <= 1) and not (c.x == 0 and c.y >= 1): grip *= 0.58
	return grip

func ensure_chunk_at(pos: Vector3) -> void:
	var cc := Vector2i(floori((pos.x + 250.0) / 500.0), floori((pos.z + 250.0) / 500.0))
	last_c = cc; _build_chunk(cc); _refresh_needed(cc, pos); _build_cd = 0.0

func _refresh_needed(cc: Vector2i, focus_pos: Vector3 = Vector3.ZERO) -> void:
	var keep: Dictionary = {}
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var key := Vector2i(cc.x + dx, cc.y + dz); keep[key] = true
			unload_queue.erase(key)
			if not chunks.has(key) and not build_queue.has(key): build_queue.append(key)
	for k: Vector2i in chunks.keys():
		if not keep.has(k) and not unload_queue.has(k): unload_queue.append(k)
	var fx := Vector2(focus_pos.x, focus_pos.z)
	build_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(float(a.x) * 500.0, float(a.y) * 500.0).distance_squared_to(fx) < Vector2(float(b.x) * 500.0, float(b.y) * 500.0).distance_squared_to(fx))

func _prune_hooks() -> void:
	for arr_k in ["toll_gates", "showrooms"]:
		var kept: Array = []
		for item in hooks[arr_k]:
			var nd = item["piv"] if item is Dictionary else item
			if is_instance_valid(nd): kept.append(item)
		hooks[arr_k] = kept

func _dedup_vec(arr: Array) -> Array:
	var out: Array = []
	for v: Vector3 in arr:
		var dup: bool = false
		for e: Vector3 in out:
			if e.distance_squared_to(v) < 4.0: dup = true; break
		if not dup: out.append(v)
	return out

func _build_chunk(key: Vector2i) -> void:
	if chunks.has(key): return
	var ch := Node3D.new(); ch.name = "Chunk_%d_%d" % [key.x, key.y]; add_child(ch); chunks[key] = ch
	var ox: float = float(key.x) * 500.0; var oz: float = float(key.y) * 500.0
	var is_city: bool = key.y <= 0 and abs(key.x) <= 1
	var is_hwy: bool = key.x == 0 and key.y >= 1
	var is_ghats: bool = key != Vector2i(0, 0) and not is_city and not is_hwy
	if not is_ghats: add_solid_box(ch, Vector3(500, 1.0, 500), Vector3(ox, -0.53, oz), pbr.grass)
	if key == Vector2i(0, 0): AcademyClass.build(ch, pbr, bm, self)
	elif is_city: CityClass.build(ch, key.x, key.y, pbr, bm, self, hooks)
	elif is_hwy: HighwayClass.build(ch, key.x, key.y, pbr, bm, self, hooks)
	else: GhatsClass.build(ch, key.x, key.y, pbr, bm, self)
	hooks["fuel_pads"] = _dedup_vec(hooks["fuel_pads"])
	hooks["speed_cams"] = _dedup_vec(hooks["speed_cams"])

func step(delta: float, veh, kmh: float) -> String:
	var pos: Vector3 = veh.global_position; _horizon_ring.global_position = Vector3(pos.x, 0.0, pos.z)
	var vel: Vector3 = veh.linear_velocity if veh is RigidBody3D else Vector3.ZERO
	var look_pos: Vector3 = pos + vel * 5.0
	var cc := Vector2i(floori((pos.x + 250.0) / 500.0), floori((pos.z + 250.0) / 500.0))
	if cc != last_c: last_c = cc; _refresh_needed(cc, look_pos); _build_cd = 0.0
	if not unload_queue.is_empty():
		var uk: Vector2i = unload_queue.pop_front()
		if (absi(uk.x - last_c.x) > 1 or absi(uk.y - last_c.y) > 1) and chunks.has(uk):
			(chunks[uk] as Node3D).queue_free(); chunks.erase(uk); _prune_hooks()
	if not chunks.has(cc): _build_chunk(cc)
	elif not build_queue.is_empty():
		_build_cd -= delta
		if _build_cd <= 0.0:
			var fx := Vector2(look_pos.x, look_pos.z)
			build_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(float(a.x) * 500.0, float(a.y) * 500.0).distance_squared_to(fx) < Vector2(float(b.x) * 500.0, float(b.y) * 500.0).distance_squared_to(fx))
			var nk: Vector2i = build_queue.pop_front()
			if not chunks.has(nk) and absi(nk.x - last_c.x) <= 1 and absi(nk.y - last_c.y) <= 1:
				_build_chunk(nk); _build_cd = 0.22
	for sh in hooks["showrooms"]:
		if is_instance_valid(sh): (sh as Node3D).rotation.y += delta * 0.65
	for tg in hooks["toll_gates"]:
		var piv = tg["piv"]
		if is_instance_valid(piv):
			var open_g: bool = pos.distance_to(tg["pos"]) < 24.0
			piv.rotation.z = lerpf(piv.rotation.z, deg_to_rad(75.0) if open_g else 0.0, clampf(delta * 5.0, 0.0, 1.0))
	for fp: Vector3 in hooks["fuel_pads"]:
		if pos.distance_to(fp) < 10.0 and kmh < 5.0 and veh.fuel < 99.5:
			veh.refuel(delta * 28.0); return "REFUELING... %d%%" % int(veh.fuel)
	if _cam_cd > 0.0: _cam_cd -= delta
	else:
		for sc: Vector3 in hooks["speed_cams"]:
			if absf(pos.z - sc.z) < 4.5 and absf(pos.x - sc.x) < 18.0 and kmh > 85.0:
				_cam_cd = 5.0; return "SPEED CAMERA FLASH! (%d KMH > 80)" % int(kmh)
	return ""

func add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new(); mi.mesh = _get_box(sz, mat); mi.position = pos; mi.rotation_degrees = rot
	if sz.y < 0.35 or sz.x > 14.0 or sz.z > 24.0: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

func add_solid_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var sb := StaticBody3D.new(); sb.position = pos; sb.rotation_degrees = rot
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = sz; cs.shape = bs; sb.add_child(cs)
	add_box(sb, sz, Vector3.ZERO, mat); parent.add_child(sb)

func add_road(parent: Node3D, pos: Vector3, size: Vector3, curb_gaps: Array = [], rot_deg: Vector3 = Vector3.ZERO) -> void:
	var sb := StaticBody3D.new(); sb.position = Vector3(pos.x, 0.06, pos.z); sb.rotation_degrees = rot_deg
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = size; cs.shape = bs; sb.add_child(cs)
	add_box(sb, size, Vector3.ZERO, pbr.asphalt_mat); var top_y: float = size.y * 0.5 + 0.014
	if not curb_gaps.is_empty():
		for sx in [-size.x * 0.5 + 0.5, size.x * 0.5 - 0.5]: add_box(sb, Vector3(0.24, 0.018, size.z), Vector3(sx, top_y, 0), pbr.line_white)
		for span in curb_gaps:
			var cz: float = (span[0] + span[1]) * 0.5; var lz: float = span[1] - span[0]
			for sd in span[2]:
				var cx: float = sd * (size.x * 0.5 + 0.9)
				add_box(sb, Vector3(1.8, 0.22, lz), Vector3(cx, 0.06, cz), pbr.curb); add_box(sb, Vector3(1.4, 0.06, lz), Vector3(cx + sd * 1.6, 0.0, cz), pbr.gravel)
	var dashes: int = int(size.z / 16.0)
	if dashes > 0 and size.x < 40.0:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _dash_mesh; mm.instance_count = dashes
		for i in dashes: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, top_y + 0.004, -size.z * 0.5 + 8.0 + i * 16.0)))
		var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = pbr.line_yellow; mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mmi.visibility_range_end = 300.0; sb.add_child(mmi)
	parent.add_child(sb)

func scatter_trees_and_lamps(parent: Node3D, ox: float, oz: float, z0: float, z1: float, with_lamps: bool) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = int(ox + oz) + 71
	var tr_xfs: Array[Transform3D] = []; var lf_xfs: Array[Transform3D] = []; var lf_c: Array = []; var lf_cu: Array = []
	var greens := [Color(0.22, 0.44, 0.16), Color(0.28, 0.52, 0.18), Color(0.18, 0.38, 0.14)]
	for z in range(int(z0), int(z1), 32):
		if absf(float(z)) < 24.0: continue
		for sx in [-18.5, 18.5]:
			var sc: float = rng.randf_range(0.85, 1.25); var p := Vector3(ox + sx, 0, oz + float(z))
			tr_xfs.append(Transform3D(Basis().scaled(Vector3(sc, sc, sc)), p + Vector3(0, 1.7 * sc, 0)))
			for r_y in [0.0, 1.1, 2.2]:
				var ls: float = sc * 1.9; lf_xfs.append(Transform3D(Basis(Vector3.UP, r_y).scaled(Vector3(ls, ls * 0.9, ls)), p + Vector3(0, 3.8 * sc, 0)))
				lf_c.append(greens[rng.randi() % 3]); lf_cu.append(Color(rng.randf(), 0, 0, 0))
	_mm(parent, _trunk_mesh, pbr.wood, tr_xfs, [], [], false, 320.0)
	_mm(parent, _leaf_mesh, pbr.foliage_mat, lf_xfs, lf_c, lf_cu, true, 300.0)
	if with_lamps:
		var pl_xfs: Array[Transform3D] = []; var hd_xfs: Array[Transform3D] = []; var pool_xfs: Array[Transform3D] = []
		for z in range(int(z0), int(z1), 44):
			if absf(float(z)) < 22.0: continue
			for sx in [-12.2, 12.2]:
				var d: float = -1.0 if sx > 0 else 1.0
				pl_xfs.append(Transform3D(Basis(), Vector3(ox + sx, 3.2, oz + float(z))))
				hd_xfs.append(Transform3D(Basis(), Vector3(ox + sx + d * 1.6, 6.2, oz + float(z))))
				pool_xfs.append(Transform3D(Basis(), Vector3(ox + sx + d * 2.4, 0.135, oz + float(z))))
		_mm(parent, _pole_mesh, bm.metal_mat, pl_xfs, [], [], false, 300.0)
		_mm(parent, _head_mesh, pbr.lamp_head_mat, hd_xfs, [], [], true, 240.0)
		_mm(parent, _pool_mesh, pbr.lamp_pool_mat, pool_xfs, [], [], true, 220.0)

func _mm(parent: Node3D, m: Mesh, mat: Material, xfs: Array[Transform3D], cols: Array = [], cust: Array = [], no_shadow: bool = false, vis_end: float = 0.0) -> void:
	if xfs.is_empty(): return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not cols.is_empty(); mm.use_custom_data = not cust.is_empty(); mm.mesh = m; mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		if mm.use_colors: mm.set_instance_color(i, cols[i])
		if mm.use_custom_data: mm.set_instance_custom_data(i, cust[i])
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = mat
	if no_shadow: mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_end > 0.0: mmi.visibility_range_end = vis_end
	parent.add_child(mmi)
