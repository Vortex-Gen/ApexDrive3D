extends Node3D
var m; var zoom := 1.0; var fingers := {}; var yaw := 0.0; var pos := Vector3.ZERO; var preset := -1
var sw: Node3D; var sw_base: Basis; var eye := Vector3(0.38, 1.12, -0.06); var glb; var joints := []; var t := 0.0

func setup(main) -> void:
    m = main; glb = m.car.vis.get("ext_glb")
    if glb != null: _fix_car()
    _knees(); _skyline(); _grass(); _glass(); _drains()

func _grass() -> void:
    var nz := FastNoiseLite.new(); nz.frequency = 0.06; nz.fractal_octaves = 4
    var g := Gradient.new(); g.set_color(0, Color(0.16, 0.26, 0.08)); g.set_color(1, Color(0.52, 0.62, 0.28)); g.add_point(0.5, Color(0.30, 0.45, 0.16))
    var tx := NoiseTexture2D.new(); tx.noise = nz; tx.seamless = true; tx.width = 256; tx.height = 256; tx.color_ramp = g
    var gm: StandardMaterial3D = m.pbr.grass
    gm.albedo_texture = tx; gm.albedo_color = Color.WHITE; gm.uv1_triplanar = false; gm.uv1_world_triplanar = false; gm.uv1_scale = Vector3(24.0, 24.0, 24.0)

func _fix_car() -> void:
    for n in m.car.vis["body_root"].find_children("*", "GeometryInstance3D", true, false):
        if not (n is CPUParticles3D or glb.is_ancestor_of(n)): n.visible = false
    var parts: Array = glb.find_children("InteriorSteeringWheel*", "MeshInstance3D", true, false)
    if parts.is_empty(): return
    var box: AABB
    for i in parts.size():
        var a: AABB = m.car._to_root(parts[i], glb) * parts[i].mesh.get_aabb()
        box = a if i == 0 else box.merge(a)
    var c: Vector3 = box.get_center()
    sw = Node3D.new(); sw.position = c; glb.add_child(sw); sw_base = sw.basis
    for p in parts:
        var xf: Transform3D = m.car._to_root(p, glb); xf.origin -= c
        p.get_parent().remove_child(p); p.owner = null; sw.add_child(p); p.transform = xf
    eye = (glb.transform * c) + Vector3(0, 0.42, -0.45)

func _knees() -> void:
    var rig: Dictionary = m.walker.rig
    if rig.has("glb"): return
    for spec in [["leg_l", -0.38, 1], ["leg_r", -0.38, 1], ["arm_l", -0.22, 1], ["arm_r", -0.22, 1]]:
        var limb: Node3D = rig[spec[0]]; var kids := limb.get_children()
        var j := Node3D.new(); j.position = Vector3(0, spec[1], 0); limb.add_child(j); joints.append(j)
        for i in range(spec[2], kids.size()):
            limb.remove_child(kids[i]); j.add_child(kids[i]); kids[i].position.y -= spec[1]

func _skyline() -> void:
    var ring: Node3D = m.world_stream._horizon_ring
    for ch in ring.get_children(): ch.visible = false
    var img := Image.create(32, 32, false, Image.FORMAT_RGB8); img.fill(Color(0.75, 0.73, 0.70))
    for x in 4:
        for y in 4: img.fill_rect(Rect2i(x * 8 + 2, y * 8 + 2, 5, 5), Color(0.12, 0.2, 0.3) if (x * 3 + y) % 5 else Color(0.9, 0.8, 0.5))
    var tex := ImageTexture.create_from_image(img); var mats: Array[StandardMaterial3D] = []
    for col: Color in [Color(0.85, 0.72, 0.62), Color(0.55, 0.68, 0.82), Color(0.75, 0.75, 0.78)]:
        var mt := StandardMaterial3D.new(); mt.albedo_texture = tex; mt.albedo_color = col; mt.uv1_scale = Vector3(1.5, 4.0, 1.0); mats.append(mt)
    var xfs: Array = [[], [], []]
    var rng := RandomNumberGenerator.new(); rng.seed = 7
    for i in 110:
        var a := TAU * i / 110.0; var r := rng.randf_range(560.0, 690.0); var h := rng.randf_range(25.0, 150.0)
        var sx := rng.randf_range(18.0, 34.0); var sz := rng.randf_range(18.0, 34.0)
        xfs[i % 3].append(Transform3D(Basis().scaled(Vector3(sx, h, sz)), Vector3(sin(a) * r, h * 0.5 - 2.0, cos(a) * r)))
    var unit_bm := BoxMesh.new(); unit_bm.size = Vector3.ONE
    for mi_i in 3:
        var arr: Array = xfs[mi_i]
        if arr.is_empty(): continue
        var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = unit_bm; mm.instance_count = arr.size()
        for j in arr.size(): mm.set_instance_transform(j, arr[j] as Transform3D)
        var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = mats[mi_i]
        mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ring.add_child(mmi)

func _input(e: InputEvent) -> void:
    if e is InputEventScreenTouch:
        if e.pressed and not m._is_ui_zone(e.position): fingers[e.index] = e.position
        else: fingers.erase(e.index)
    elif e is InputEventScreenDrag and fingers.has(e.index):
        if fingers.size() == 2:
            var k := fingers.keys(); var other: Vector2 = fingers[k[0] if k[1] == e.index else k[1]]
            var old: float = fingers[e.index].distance_to(other); var new: float = e.position.distance_to(other)
            if new > 20.0: zoom = clampf(zoom * old / new, 0.55, 2.4)
        fingers[e.index] = e.position
    elif e is InputEventMouseButton and e.pressed:
        if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(0.55, zoom * 0.9)
        elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(2.4, zoom * 1.1)

func _physics_process(d: float) -> void:
    var env: Environment = m.world_env.environment
    if preset != m.env_mgr.current_preset:
        preset = m.env_mgr.current_preset
        if preset != 4: pass
        if preset != 2: pass
    var car = m.car; var v = m.active_veh; var cam: Camera3D = m.cam
    if sw != null: sw.basis = Basis(Vector3(0, -0.38, 0.92).normalized(), -car.steering * 5.0) * sw_base
    var foot: bool = m.walker.active
    for k in ["r_torso", "ua_l", "fa_l", "ua_r", "fa_r"]:
        if m.bike.vis.has(k): m.bike.vis[k].visible = not foot
    if foot: _walk_anim(d)
    var tgt: Node3D = m.walker if foot else v
    var p := tgt.get_global_transform_interpolated()
    if not foot and v.cam_mode != 0:
        pos = Vector3.ZERO
        if v.cam_mode == 2 and v == car and glb != null:
            cam.global_position = p * eye
            var cy: float = m.cam_rig.cockpit_yaw
            cam.look_at(p * (eye + Vector3(sin(cy) * 10.0, -0.7 + m.cam_rig.cockpit_pitch * 6.0, cos(cy) * 10.0)), p.basis.y)
            cam.fov = 78.0; cam.near = 0.05
        return
    cam.near = 0.08
    var kmh: float = 0.0 if foot else v.linear_velocity.length() * 3.6
    var heading := atan2(p.basis.z.x, p.basis.z.z)
    yaw = lerp_angle(yaw, heading, minf(1.0, d * (2.5 if foot else 4.0)))
    var a: float = yaw - m.cam_rig.orbit_yaw; var pitch: float = m.cam_rig.orbit_pitch * 0.8 + 0.02
    var dist: float = (3.4 if foot else (4.2 if m.is_bike else 5.8)) * zoom + kmh * 0.008
    var bob: float = absf(sin(m.walker.phase)) * 0.045 if (foot and Vector2(m.walker.velocity.x, m.walker.velocity.z).length() > 0.4) else 0.0
    var pivot := p.origin + Vector3(0, (1.5 + bob) if foot else 1.1, 0)
    var want := pivot + Vector3(-sin(a) * cos(pitch), sin(pitch), -cos(a) * cos(pitch)) * dist
    var ex: Array[RID] = [tgt.get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pivot, want, 1, ex))
    if not hit.is_empty(): want = hit["position"].lerp(pivot, 0.08)
    if pos == Vector3.ZERO or pos.distance_to(want) > 20.0: pos = want
    pos = pos.lerp(want, minf(1.0, d * 14.0))
    cam.global_position = pos; cam.look_at(pivot + Vector3(0, 0.15, 0), Vector3.UP)
    cam.fov = lerpf(62.0, 80.0, clampf(kmh / 180.0, 0.0, 1.0))

func _walk_anim(d: float) -> void:
    if joints.is_empty(): return
    var w = m.walker; var s: float = Vector2(w.velocity.x, w.velocity.z).length(); var run: float = clampf((s - 3.6) / 3.6, 0.0, 1.0)
    var moving := 1.0 if s > 0.2 else 0.0; var c := cos(w.phase); t += d
    joints[0].rotation.x = maxf(0.0, -c) * (0.7 + run) * moving; joints[1].rotation.x = maxf(0.0, c) * (0.7 + run) * moving
    for i in [2, 3]: joints[i].rotation.x = -(0.2 + run * 1.2) * moving
    var root: Node3D = w.rig["root"]
    root.rotation.x = lerpf(root.rotation.x, run * 0.22, d * 8.0)
    root.position.y = absf(sin(w.phase)) * (0.04 + run * 0.07) * moving + sin(t * 2.0) * 0.008 * (1.0 - moving)

func _glass() -> void:
    if glb == null: return
    var mt := StandardMaterial3D.new(); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_color = Color(0.55, 0.7, 0.8, 0.12)
    mt.roughness = 0.03; mt.metallic = 0.4; mt.cull_mode = BaseMaterial3D.CULL_DISABLED
    for n in glb.find_children("*", "MeshInstance3D", true, false):
        var s := String(n.name)
        if ("indshield" in s or "indow" in s) and not ("Gasket" in s or "Wiper" in s): n.material_override = mt

func _multi(mesh: Mesh, spots: Array) -> void:
    var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = spots.size()
    for i in spots.size(): mm.set_instance_transform(i, Transform3D(Basis(), spots[i]))
    var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; add_child(mi)

func _drains() -> void:
    var img := Image.create(32, 64, false, Image.FORMAT_RGB8); img.fill(Color(0.28, 0.28, 0.29))
    for y in range(4, 60, 8): img.fill_rect(Rect2i(4, y, 24, 4), Color(0.02, 0.02, 0.02))
    var gm := StandardMaterial3D.new(); gm.albedo_texture = ImageTexture.create_from_image(img); gm.metallic = 0.7; gm.roughness = 0.45
    var grate := PlaneMesh.new(); grate.size = Vector2(0.55, 1.1); grate.material = gm
    var lid := CylinderMesh.new(); lid.top_radius = 0.45; lid.bottom_radius = 0.45; lid.height = 0.012
    var lm := StandardMaterial3D.new(); lm.albedo_color = Color(0.16, 0.15, 0.14); lm.metallic = 0.8; lm.roughness = 0.5; lid.material = lm
    var grates := []; var lids := []
    for z in range(-420, 121, 14):
        if absi(z) < 14: continue
        grates.append(Vector3(8.6, 0.131, z)); grates.append(Vector3(-8.6, 0.131, z))
        if z % 3 == 0: lids.append(Vector3(2.4, 0.128, z + 5))
    _multi(grate, grates); _multi(lid, lids)
