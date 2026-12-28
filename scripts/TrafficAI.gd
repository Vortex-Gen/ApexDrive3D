extends Node3D

const AssetLoaderClass = preload("res://scripts/AssetLoader.gd")

var cars: Array = []
var signal_mgr; var env_mgr; var pbr
var _hl_mat: StandardMaterial3D; var _bk_mat_idle: StandardMaterial3D; var _bk_mat_on: StandardMaterial3D
var _paints: Array = []; var _dark_m: StandardMaterial3D; var _glass_m: StandardMaterial3D

func _ready() -> void:
	_hl_mat = _emit(Color(0.96, 0.98, 1.0), Color(1.0, 0.96, 0.86), 0.2)
	_bk_mat_idle = _emit(Color(0.6, 0.04, 0.04), Color(1.0, 0.08, 0.06), 0.4)
	_bk_mat_on = _emit(Color(0.9, 0.08, 0.08), Color(1.0, 0.12, 0.08), 3.0)
	_dark_m = _std(Color(0.08, 0.08, 0.10), 0.2, 0.78)
	_glass_m = _std(Color(0.14, 0.20, 0.28), 0.5, 0.12)
	for c in [Color(0.75, 0.78, 0.82), Color(0.55, 0.10, 0.12), Color(0.10, 0.28, 0.52), Color(0.88, 0.70, 0.12), Color(0.14, 0.36, 0.24), Color(0.22, 0.22, 0.26)]:
		_paints.append(_std(c, 0.65, 0.26))
	_spawn_fleet(20)

func _std(col: Color, met: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.metallic = met; m.roughness = rough; return m
func _emit(col: Color, ecol: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.emission_enabled = true; m.emission = ecol; m.emission_energy_multiplier = e; return m

func _box(p: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz; bm.material = mat
	mi.mesh = bm; mi.position = pos; mi.visibility_range_end = 190.0; p.add_child(mi); return mi

func _spawn_fleet(total: int) -> void:
	var routes := [
		{"axis": "NS", "dir": 1.0,  "lane_x": 4.8,  "z0": -420.0, "z1": 120.0},
		{"axis": "NS", "dir": -1.0, "lane_x": -4.8, "z0": -420.0, "z1": 120.0},
		{"axis": "EW", "dir": 1.0,  "lane_z": -4.2, "x0": -420.0, "x1": 420.0},
		{"axis": "EW", "dir": -1.0, "lane_z": 4.2,  "x0": -420.0, "x1": 420.0},
	]
	var classes := ["SEDAN", "SUV", "MOTO", "BUS"]
	for i in total:
		var cls: String = classes[i % classes.size()]
		var rt: Dictionary = routes[i % routes.size()]
		var body := StaticBody3D.new(); body.collision_layer = 2; body.collision_mask = 1 | 2
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new()
		var sz := Vector3(1.85, 1.35, 4.2) if cls == "SEDAN" else (Vector3(2.0, 1.65, 4.5) if cls == "SUV" else (Vector3(0.6, 1.2, 2.0) if cls == "MOTO" else Vector3(2.35, 2.7, 8.2)))
		bs.size = sz; cs.shape = bs; cs.position = Vector3(0, sz.y * 0.5 + 0.1, 0); body.add_child(cs)
		var glb := AssetLoaderClass.instantiate_model("traffic", cls.to_lower(), 190.0, false)
		var pm: Material = _paints[i % _paints.size()]
		var tail_meshes: Array = []; var wheels: Array = []
		if glb != null: body.add_child(glb)
		else: _build_mesh(body, cls, pm, tail_meshes, wheels)
		var slot_t: float = float(floori(float(i) / float(routes.size()))) / float(maxi(1, floori(float(total) / float(routes.size()))))
		if rt["axis"] == "NS":
			body.position = Vector3(rt["lane_x"], 0.12, lerpf(rt["z0"], rt["z1"], slot_t))
			body.rotation.y = 0.0 if rt["dir"] > 0 else PI
		else:
			body.position = Vector3(lerpf(rt["x0"], rt["x1"], slot_t), 0.12, rt["lane_z"])
			body.rotation.y = (PI * 0.5) if rt["dir"] > 0 else (-PI * 0.5)
		add_child(body)
		cars.append({"node": body, "cls": cls, "rt": rt, "spd": 0.0, "max_spd": 11.5 if cls == "BUS" else 14.5, "tails": tail_meshes, "wheels": wheels, "len": sz.z, "wait_t": 0.0})

var _cache := {}
func _loft(key: String, st: Array) -> ArrayMesh:
	if _cache.has(key): return _cache[key]
	var ring := [Vector2(-0.82, 0.0), Vector2(0.82, 0.0), Vector2(0.98, 0.18), Vector2(1.0, 0.6), Vector2(0.92, 0.9), Vector2(0.7, 1.0), Vector2(-0.7, 1.0), Vector2(-0.92, 0.9), Vector2(-1.0, 0.6), Vector2(-0.98, 0.18)]
	var rows := []
	for s in st:
		rows.append(ring.map(func(p): return Vector3(p.x * s[3], lerpf(s[1], s[2], p.y), s[0])))
	var sf := SurfaceTool.new(); sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := ring.size()
	for i in rows.size() - 1:
		for k in n:
			var a: Vector3 = rows[i][k]; var b: Vector3 = rows[i][(k + 1) % n]; var c: Vector3 = rows[i + 1][(k + 1) % n]; var d: Vector3 = rows[i + 1][k]
			for v in [a, c, b, a, d, c]: sf.add_vertex(v)
	sf.set_smooth_group(-1)
	for k in range(1, n - 1):
		for v in [rows[0][0], rows[0][k], rows[0][k + 1]]: sf.add_vertex(v)
		for v in [rows[-1][0], rows[-1][k + 1], rows[-1][k]]: sf.add_vertex(v)
	sf.generate_normals(); _cache[key] = sf.commit(); return _cache[key]

func _part(p: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat; mi.position = pos; mi.visibility_range_end = 190.0; p.add_child(mi); return mi

func _wheel(p: Node3D, pos: Vector3, r: float) -> Node3D:
	var w := Node3D.new(); w.position = pos; p.add_child(w)
	for cfg in [[r, 0.26, _dark_m], [r * 0.66, 0.28, _std(Color(0.75, 0.77, 0.8), 0.9, 0.25)], [r * 0.14, 0.31, _dark_m]]:
		var cm := CylinderMesh.new(); cm.top_radius = cfg[0]; cm.bottom_radius = cfg[0]; cm.height = cfg[1]; cm.radial_segments = 18
		_part(w, cm, cfg[2]).rotation.z = PI * 0.5
	for i in 3: _box(w, Vector3(0.285, r * 1.2, 0.05), Vector3.ZERO, _dark_m).rotation.x = i * PI / 3.0
	return w

func _build_mesh(b: Node3D, cls: String, pm: Material, tails: Array, wheels: Array) -> void:
	if cls == "MOTO": _build_old(b, cls, pm, tails, wheels); return
	var bus := cls == "BUS"; var suv := cls == "SUV"
	var w := 1.15 if bus else (0.98 if suv else 0.91); var l := 4.1 if bus else (2.25 if suv else 2.1)
	var belt := 1.25 if bus else (1.05 if suv else 0.88); var roof := 2.75 if bus else (1.72 if suv else 1.42)
	var paint := pm.duplicate() as StandardMaterial3D
	if paint: paint.metallic = 0.65; paint.roughness = 0.18
	var body_m: Material = paint if paint else pm
	_part(b, _loft(cls + "b", [[-l, 0.35, belt - 0.12, w * 0.82], [-l + 0.25, 0.2, belt, w * 0.97], [-l * 0.4, 0.18, belt + 0.02, w], [l * 0.45, 0.18, belt, w], [l - 0.3, 0.2, belt - 0.14, w * 0.95], [l, 0.34, belt - 0.3, w * 0.76]]), body_m)
	var back := -l * (0.97 if bus else (0.92 if suv else 0.62)); var front := l * (0.95 if bus else 0.42)
	var slope := 0.12 if bus else 0.65
	_part(b, _loft(cls + "g", [[back, belt - 0.05, belt + 0.02, w * 0.9], [back + slope * 0.6, belt - 0.05, roof - 0.07, w * 0.83], [front - slope, belt - 0.05, roof - 0.07, w * 0.83], [front, belt - 0.05, belt + 0.02, w * 0.9]]), _glass_m)
	_part(b, _loft(cls + "r", [[back + slope * 0.6, roof - 0.1, roof - 0.02, w * 0.72], [(back + front) * 0.5, roof - 0.1, roof + 0.03, w * 0.76], [front - slope, roof - 0.1, roof - 0.02, w * 0.72]]), body_m)
	for sx in [w * 0.6, -w * 0.6]:
		_box(b, Vector3(0.36, 0.11, 0.08), Vector3(sx, belt - 0.33, l), _hl_mat)
		tails.append(_box(b, Vector3(0.36, 0.11, 0.08), Vector3(sx, belt - 0.2, -l), _bk_mat_idle))
		_box(b, Vector3(0.16, 0.11, 0.2), Vector3(sx * 1.78, belt + 0.1, front - 0.15), body_m)
		for z in [l * 0.63, -l * 0.63]: wheels.append(_wheel(b, Vector3(sx * 1.55, 0.22, z), 0.46 if bus else 0.34))
	_box(b, Vector3(w * 0.8, 0.14, 0.06), Vector3(0, 0.42, l), _dark_m)
	_box(b, Vector3(0.5, 0.13, 0.03), Vector3(0, 0.55, -l - 0.02), _std(Color(0.95, 0.85, 0.2), 0.0, 0.5))

func _build_old(b: Node3D, cls: String, pm: Material, tails: Array, wheels: Array) -> void:
	if cls == "MOTO":
		_box(b, Vector3(0.38, 0.45, 1.4), Vector3(0, 0.65, 0), pm); _box(b, Vector3(0.34, 0.55, 0.25), Vector3(0, 1.15, -0.1), _dark_m)
		tails.append(_box(b, Vector3(0.18, 0.07, 0.06), Vector3(0, 0.78, -0.85), _bk_mat_idle))
		_box(b, Vector3(0.20, 0.09, 0.06), Vector3(0, 0.78, 0.85), _hl_mat)
		for zp in [0.68, -0.68]: wheels.append(_box(b, Vector3(0.14, 0.58, 0.58), Vector3(0, 0.30, zp), _dark_m))
		return
	var h: float = 2.4 if cls == "BUS" else (0.95 if cls == "SUV" else 0.70); var ln: float = 8.0 if cls == "BUS" else 4.2
	var w: float = 2.3 if cls == "BUS" else 1.84
	_box(b, Vector3(w, h * 0.65, ln), Vector3(0, 0.32 + h * 0.32, 0), pm)
	if cls != "BUS": _box(b, Vector3(w * 0.82, h * 0.55, ln * 0.48), Vector3(0, 0.32 + h * 0.82, -0.2), _glass_m)
	else: _box(b, Vector3(w + 0.02, 0.75, ln * 0.88), Vector3(0, 1.85, 0), _glass_m)
	for sx in [-w * 0.35, w * 0.35]:
		_box(b, Vector3(0.30, 0.10, 0.08), Vector3(sx, 0.55, ln * 0.5 + 0.02), _hl_mat)
		tails.append(_box(b, Vector3(0.32, 0.10, 0.08), Vector3(sx, 0.62, -ln * 0.5 - 0.02), _bk_mat_idle))
	for sx in [w * 0.46, -w * 0.46]:
		for zp in [ln * 0.32, -ln * 0.32]: wheels.append(_box(b, Vector3(0.22, 0.64, 0.64), Vector3(sx, 0.32, zp), _dark_m))
func step(delta: float, veh_pos: Vector3, veh_light_mode: int, qual_idx: int) -> void:
	var max_cnt: int = [8, 14, 20][qual_idx]
	var night_mode: bool = env_mgr != null and env_mgr.current_preset >= 1
	_hl_mat.emission_energy_multiplier = 2.6 if night_mode else 0.15
	for i in cars.size():
		var c: Dictionary = cars[i]; var n: Node3D = c["node"]
		if i >= max_cnt: n.visible = false; continue
		var dist: float = n.global_position.distance_to(veh_pos)
		n.visible = dist < 190.0
		if c["wait_t"] > 0.0: c["wait_t"] -= delta
		var rt: Dictionary = c["rt"]; var axis: String = rt["axis"]; var dir: float = rt["dir"]
		var target_spd: float = float(c["max_spd"])
		var p: Vector3 = n.position

		# Check traffic signal stop line (~16m)
		if signal_mgr and signal_mgr.get_phase(axis) != 0:
			var coord: float = p.z if axis == "NS" else p.x
			var dist_stop: float = (-16.5 - coord) if dir > 0 else (coord - 16.5)
			if dist_stop > 0.0 and dist_stop < 18.0: target_spd = 0.0

		# Check safe headway behind player & other AI vehicles
		var fwd: Vector3 = n.global_transform.basis.z
		var to_pl: Vector3 = veh_pos - n.global_position
		var along_pl: float = to_pl.dot(fwd)
		if along_pl > 0.0 and along_pl < 16.0 and absf(to_pl.dot(n.global_transform.basis.x)) < 2.2:
			target_spd = 0.0
			if along_pl < (c["len"] * 0.5 + 2.5): c["wait_t"] = 1.5
		for j in cars.size():
			if j == i or not cars[j]["node"].visible: continue
			var to_o: Vector3 = cars[j]["node"].global_position - n.global_position
			var al: float = to_o.dot(fwd)
			if al > 0.0 and al < 14.0 and absf(to_o.dot(n.global_transform.basis.x)) < 1.8:
				target_spd = minf(target_spd, float(cars[j]["spd"]) * 0.85)
				if al < 7.0: target_spd = 0.0
		if c["wait_t"] > 0.0: target_spd = 0.0

		c["spd"] = move_toward(float(c["spd"]), target_spd, delta * (14.0 if target_spd < c["spd"] else 6.0))
		var braking: bool = c["spd"] < 1.0 or target_spd < c["spd"] - 1.5
		for tm in c["tails"]: (tm as MeshInstance3D).material_override = _bk_mat_on if braking else _bk_mat_idle
		if c["spd"] > 0.05:
			if axis == "NS":
				p.z += dir * c["spd"] * delta
				if p.z > rt["z1"]: p.z = rt["z0"]
				elif p.z < rt["z0"]: p.z = rt["z1"]
			else:
				p.x += dir * c["spd"] * delta
				if p.x > rt["x1"]: p.x = rt["x0"]
				elif p.x < rt["x0"]: p.x = rt["x1"]
			n.position = p
			for wh in c["wheels"]: (wh as Node3D).rotation.x += c["spd"] * delta * 2.5
		if night_mode and veh_light_mode == 2 and dist < 45.0 and along_pl > 0.0:
			_hl_mat.emission_energy_multiplier = 4.5 if (int(Time.get_ticks_msec() / 180.0) % 2 == 0) else 2.0
