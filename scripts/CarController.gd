extends VehicleBody3D

signal impact_hit(strength: float, hit_pos: Vector3)

const CarVisualsClass = preload("res://scripts/CarVisuals.gd")
const CarAudioClass = preload("res://scripts/CarAudio.gd")
const LightConeClass = preload("res://scripts/LightCone.gd")
const SpecClass = preload("res://scripts/VehicleSpec.gd")

var pbr_ref; var vis := {}; var car_audio
var wheels: Array[VehicleWheel3D] = []; var rear_wheels: Array[VehicleWheel3D] = []; var knuckles: Array[Node3D] = []
var spec_id: String = "SEDAN"; var spec: Dictionary = SpecClass.get_car("SEDAN")
var selector: String = "D"; var _brk_in: float = 0.0
var cam_mode: int = 0; var auto_gear: bool = true; var gear: int = 1; var prev_gear: int = 1
var rpm: float = 900.0; var max_rpm: float = 7200.0; var speed_kmh: float = 0.0; var fuel: float = 100.0
var engine_running: bool = true; var nos_fuel: float = 100.0; var nos_active: bool = false
var light_mode: int = 0; var lights_on: bool = false; var ind_left: bool = false; var ind_right: bool = false
var hazard_on: bool = false; var wipers_on: bool = false; var horn_on: bool = false
var abs_active: bool = false; var slip_amount: float = 0.0; var vehicle_class: String = "SEDAN"
var surface_grip_mult: float = 1.0; var night_dim: bool = false; var tune := {"stage": 0, "susp_h": 0.0, "paint_i": -1}
var _lcone; var _ind_t: float = 0.0; var _abs_t: float = 0.0; var _gas_s: float = 0.0; var _mir_t: float = 0.0
var _wiper_t: float = 0.0; var _shift_anim_t: float = 0.0; var _prev_vel := Vector3.ZERO
var _stalk_l: Node3D; var _stalk_r: Node3D; var _siren_root: Node3D; var _siren_r: StandardMaterial3D; var _siren_b: StandardMaterial3D; var _nos_pts: CPUParticles3D
var _hit_cd: float = 0.0

const GEAR_RATIOS := {1: 3.40, 2: 2.25, 3: 1.56, 4: 1.15, 5: 0.88, 6: 0.70}
const GEAR_ROT := {-1: Vector3(-16, 0, -14), 0: Vector3.ZERO, 1: Vector3(16, 0, 14), 2: Vector3(-16, 0, 14), 3: Vector3(16, 0, 0), 4: Vector3(-16, 0, 0), 5: Vector3(16, 0, -14), 6: Vector3(-16, 0, -14)}

func _ready() -> void:
	collision_layer = 2; collision_mask = 1 | 2; contact_monitor = true; max_contacts_reported = 4
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; center_of_mass = Vector3(0.0, -0.38, 0.12)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.90, 0.72, 4.46)
	cs.shape = bs; cs.position = Vector3(0, 0.56, 0); add_child(cs)
	var cv = CarVisualsClass.new(pbr_ref); vis = cv.build_sedan(self, spec.get("model", "sedan"))
	_build_wheels(cv); _add_cockpit_extras(); _use_glb()
	car_audio = CarAudioClass.new(); add_child(car_audio); _lcone = LightConeClass.new(); add_child(_lcone)
	apply_spec(spec_id)

func _add_cockpit_extras() -> void:
	var root: Node3D = vis["body_root"]; var sw: Node3D = vis["steer_wheel"]
	var stk_m := StandardMaterial3D.new(); stk_m.albedo_color = Color(0.08, 0.08, 0.10); stk_m.roughness = 0.6
	_stalk_l = Node3D.new(); _stalk_l.position = Vector3(0.09, 0.0, 0.07); sw.get_parent().add_child(_stalk_l)
	var slm := MeshInstance3D.new(); var sb := BoxMesh.new(); sb.size = Vector3(0.11, 0.018, 0.018); sb.material = stk_m; slm.mesh = sb; slm.position = Vector3(0.06, 0, 0); _stalk_l.add_child(slm)
	_stalk_r = Node3D.new(); _stalk_r.position = Vector3(-0.09, 0.0, 0.07); sw.get_parent().add_child(_stalk_r)
	var srm := slm.duplicate(); srm.position = Vector3(-0.06, 0, 0); _stalk_r.add_child(srm)
	_siren_root = Node3D.new(); _siren_root.position = Vector3(0, 1.41, -0.18); _siren_root.visible = false; root.add_child(_siren_root)
	_siren_r = StandardMaterial3D.new(); _siren_r.albedo_color = Color.RED; _siren_r.emission_enabled = true; _siren_r.emission = Color.RED
	_siren_b = StandardMaterial3D.new(); _siren_b.albedo_color = Color.BLUE; _siren_b.emission_enabled = true; _siren_b.emission = Color(0.15, 0.45, 1.0)
	for sx in [[0.28, _siren_r], [-0.28, _siren_b]]:
		var sm := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.48, 0.11, 0.22); b.material = sx[1]; sm.mesh = b; sm.position = Vector3(sx[0], 0, 0); _siren_root.add_child(sm)
	_nos_pts = vis["ex_pt"].duplicate(); _nos_pts.position = Vector3(0.55, 0.21, -2.38); _nos_pts.emitting = false
	var ng := Gradient.new(); ng.set_color(0, Color(0.2, 0.75, 1.0, 0.85)); ng.set_color(1, Color(0.2, 0.75, 1.0, 0.0))
	_nos_pts.color_ramp = ng; root.add_child(_nos_pts)

func apply_spec(id: String) -> void:
	spec_id = id; spec = SpecClass.get_car(id); mass = float(spec["mass"]); max_rpm = float(spec["max_rpm"]); vehicle_class = spec["name"]
	_siren_root.visible = bool(spec.get("siren", false))
	apply_tuning(tune)

func apply_tuning(t: Dictionary) -> void:
	tune = t
	var pi: int = int(t.get("paint_i", -1))
	var col: Color = SpecClass.PAINTS[pi]["col"] if (pi >= 0 and pi < SpecClass.PAINTS.size()) else spec["col"]
	var met: float = float(SpecClass.PAINTS[pi]["met"]) if (pi >= 0 and pi < SpecClass.PAINTS.size()) else float(spec["met"])
	pbr_ref.car_paint.set_shader_parameter("vehicle_color", col); pbr_ref.car_paint.set_shader_parameter("metallic_amount", met)
	var sh: float = float(t.get("susp_h", 0.0))
	for i in wheels.size():
		wheels[i].suspension_stiffness = float(spec["susp"]); wheels[i].wheel_rest_length = clampf(0.25 + sh, 0.15, 0.40)
		wheels[i].wheel_friction_slip = float(spec["grip"]) + (0.3 if i < 2 else -0.2)

func _build_wheels(cv) -> void:
	for sp in [["FL", Vector3(0.90, 0.36, 1.38), true], ["FR", Vector3(-0.90, 0.36, 1.38), true], ["RL", Vector3(0.90, 0.36, -1.36), false], ["RR", Vector3(-0.90, 0.36, -1.36), false]]:
		var w := VehicleWheel3D.new(); w.name = sp[0]; w.position = sp[1]; w.use_as_steering = sp[2]; w.use_as_traction = true
		w.wheel_radius = 0.36; w.wheel_rest_length = 0.25; w.suspension_travel = 0.18; w.suspension_max_force = 9500.0
		w.damping_compression = 2.8; w.damping_relaxation = 3.6; w.wheel_roll_influence = 0.08
		var kn: Node3D = cv.attach_wheel_visual(w, self, sp[1]); add_child(w); wheels.append(w); knuckles.append(kn)
		if not sp[2]: rear_wheels.append(w)

func _solve_arm(sh: Node3D, target_pos: Vector3, ua: MeshInstance3D, fa: MeshInstance3D, hint_local: Vector3) -> void:
	var sp: Vector3 = sh.global_position; var mid: Vector3 = (sp + target_pos) * 0.5 + (global_transform.basis * hint_local)
	ua.global_position = (sp + mid) * 0.5
	if ua.global_position.distance_squared_to(mid) > 0.0001: ua.look_at(mid, global_transform.basis.y)
	fa.global_position = (mid + target_pos) * 0.5
	if fa.global_position.distance_squared_to(target_pos) > 0.0001: fa.look_at(target_pos, global_transform.basis.y)

func drive_step(delta: float, steer_in: float, gas: float, brk: float, handbrake: bool) -> float:
	speed_kmh = linear_velocity.length() * 3.6
	steering = move_toward(steering, steer_in * lerpf(0.50, 0.15, clampf(speed_kmh / 145.0, 0.0, 1.0)), delta * (3.2 if absf(steer_in) > 0.05 else 5.8))
	vis["steer_wheel"].rotation.z = -steering * 2.4; vis["driver_head"].visible = (cam_mode != 2)
	if vis.get("ext_glb") != null: vis["ext_glb"].visible = true
	vis["torso"].rotation.z = lerpf(vis["torso"].rotation.z, clampf(steering * clampf(speed_kmh / 60.0, 0.0, 1.0) * 0.14, -0.14, 0.14), clampf(delta * 6.0, 0.0, 1.0))
	var min_skid: float = 1.0
	for i in wheels.size():
		knuckles[i].rotation.y = wheels[i].steering; var ao: MeshInstance3D = vis["w_aos"][i]; var in_c: bool = wheels[i].is_in_contact(); ao.visible = in_c
		if in_c: ao.global_position = wheels[i].get_contact_point() + wheels[i].get_contact_normal() * 0.02; ao.rotation.y = rotation.y; min_skid = minf(min_skid, wheels[i].get_skidinfo())
	var can_drive: bool = engine_running and fuel > 0.0
	_brk_in = brk; var tg: float = gas if can_drive else 0.0
	_gas_s = move_toward(_gas_s, tg, delta * (2.6 if tg > _gas_s else 6.0))
	if can_drive and _gas_s > 0.05: fuel = maxf(0.0, fuel - _gas_s * delta * 0.04)
	if nos_active and can_drive and nos_fuel > 0.0 and _gas_s > 0.1: nos_fuel = maxf(0.0, nos_fuel - delta * 24.0)
	else: nos_active = false; nos_fuel = minf(100.0, nos_fuel + delta * 3.5)
	if _nos_pts: _nos_pts.emitting = nos_active
	if selector == "P" or selector == "N": gear = 0
	elif selector == "R": gear = -1
	else:
		if gear <= 0: gear = 1
		if auto_gear:
			if speed_kmh > 32.0 and gear == 1: gear = 2
			elif speed_kmh > 62.0 and gear == 2: gear = 3
			elif speed_kmh > 96.0 and gear == 3: gear = 4
			elif speed_kmh > 132.0 and gear == 4: gear = 5
			elif speed_kmh > 168.0 and gear == 5: gear = 6
			elif speed_kmh < 22.0 and gear == 2: gear = 1
			elif speed_kmh < 50.0 and gear == 3: gear = 2
			elif speed_kmh < 82.0 and gear == 4: gear = 3
			elif speed_kmh < 118.0 and gear == 5: gear = 4
			elif speed_kmh < 152.0 and gear == 6: gear = 5
	var ratio: float = float(GEAR_RATIOS.get(gear, 0.0)); var stage_m: float = 1.0 + float(tune.get("stage", 0)) * 0.16 + (0.45 if nos_active else 0.0)
	var target_rpm: float = clampf(900.0 + speed_kmh * 44.0 * maxf(0.65, ratio * 0.58) + _gas_s * (max_rpm * 0.22), 850.0, max_rpm) if engine_running else 0.0
	if gear == 0 and engine_running: target_rpm = 900.0 + _gas_s * (max_rpm - 900.0)
	if gear != prev_gear:
		rpm = maxf(1350.0, rpm * 0.72) if engine_running else 0.0; prev_gear = gear; _shift_anim_t = 0.35
		if car_audio and engine_running: car_audio.play_shift()
	_shift_anim_t = maxf(0.0, _shift_anim_t - delta); rpm = move_toward(rpm, target_rpm, delta * 4600.0)
	for i in wheels.size(): wheels[i].wheel_friction_slip = 1.15 if (handbrake and i >= 2) else (float(spec["grip"]) + (-0.2 if i >= 2 else 0.3)) * surface_grip_mult
	_abs_t += delta * 24.0; abs_active = false
	var slope: bool = speed_kmh < 2.0 and absf(global_transform.basis.z.y) > 0.04
	if selector == "P": engine_force = 0.0; brake = 60.0
	elif handbrake: engine_force = 0.0; brake = 42.0
	elif brk > 0.1:
		abs_active = speed_kmh > 25.0 and brk > 0.8; engine_force = 0.0
		brake = 40.0 * brk * (0.88 if (abs_active and int(_abs_t) % 2 == 0) else 1.0)
	elif can_drive and gear == -1:
		brake = 0.0
		if _gas_s > 0.05: engine_force = -2550.0 * stage_m * _gas_s if speed_kmh < 35.0 else 0.0
		elif speed_kmh < 6.0: engine_force = -420.0
		else: engine_force = 0.0; brake = 5.0
	elif can_drive and gear > 0 and _gas_s > 0.05: engine_force = float(spec["torque"]) * stage_m * ratio * _gas_s; brake = 0.0
	elif slope and gear != 0: engine_force = 0.0; brake = 26.0
	elif can_drive and gear > 0 and speed_kmh < 7.0: engine_force = 460.0; brake = 0.0
	else: engine_force = 0.0; brake = 1.0 if gear == 0 else 4.5 + ratio * 1.5
	var accel_local := (linear_velocity - _prev_vel) / maxf(delta, 0.001); _prev_vel = linear_velocity
	_hit_cd = maxf(0.0, _hit_cd - delta)
	if _hit_cd <= 0.0 and accel_local.length() > 28.0 and get_contact_count() > 0:
		_hit_cd = 0.28; impact_hit.emit(clampf((accel_local.length() - 28.0) / 55.0, 0.15, 1.0), to_global(Vector3(0, 0.5, 1.9)))
	vis["body_root"].rotation.x = lerpf(vis["body_root"].rotation.x, clampf(-accel_local.dot(global_transform.basis.z) * 0.0022, -0.04, 0.04), clampf(delta * 8.0, 0.0, 1.0))
	vis["body_root"].rotation.z = lerpf(vis["body_root"].rotation.z, clampf(steering * clampf(speed_kmh / 55.0, 0.0, 1.0) * 0.055, -0.045, 0.045), clampf(delta * 8.0, 0.0, 1.0))
	_solve_arm(vis["sh_l"], vis["hand_l"].global_position, vis["ua_l"], vis["fa_l"], Vector3(0.08, -0.10, 0.0))
	var r_tgt: Vector3 = vis["hand_r"].global_position.lerp(vis["gear_knob"].global_position, 1.0 if _shift_anim_t > 0.08 else 0.0)
	vis["r_hand_vis"].global_position = r_tgt; _solve_arm(vis["sh_r"], r_tgt, vis["ua_r"], vis["fa_r"], Vector3(-0.08, -0.10, 0.0))
	vis["gear_piv"].rotation_degrees = vis["gear_piv"].rotation_degrees.lerp(GEAR_ROT.get(gear, Vector3.ZERO), clampf(delta * 12.0, 0.0, 1.0))
	vis["hb_piv"].rotation.x = lerpf(vis["hb_piv"].rotation.x, deg_to_rad(28.0 if handbrake else 0.0), clampf(delta * 12.0, 0.0, 1.0))
	vis["ped_b"].rotation.x = deg_to_rad(42.0 if brk > 0.1 else 25.0); vis["ped_g"].rotation.x = deg_to_rad(46.0 if gas > 0.1 else 30.0)
	vis["brake_mat"].emission_energy_multiplier = 3.6 if (brk > 0.1 or handbrake) else 0.55
	vis["rev_mat"].emission_energy_multiplier = 2.6 if gear == -1 else 0.0
	_ind_t += delta * 4.5; var blink_b: bool = (int(_ind_t) % 2 == 0); var blink: float = 3.2 if blink_b else 0.0
	var show_l: bool = ind_left or hazard_on; var show_r: bool = ind_right or hazard_on
	vis["ind_l_mat"].emission_energy_multiplier = blink if show_l else 0.0; vis["ind_r_mat"].emission_energy_multiplier = blink if show_r else 0.0
	_stalk_l.rotation.z = lerpf(_stalk_l.rotation.z, 0.28 if ind_left else (-0.28 if ind_right else 0.0), clampf(delta * 12.0, 0.0, 1.0))
	_stalk_r.rotation.z = lerpf(_stalk_r.rotation.z, -0.26 if wipers_on else 0.0, clampf(delta * 12.0, 0.0, 1.0))
	if _siren_root.visible:
		var sb: bool = (int(_ind_t * 2.0) % 2 == 0)
		_siren_r.emission_energy_multiplier = 4.2 if sb else 0.2; _siren_b.emission_energy_multiplier = 0.2 if sb else 4.2
	slip_amount = clampf(1.0 - min_skid, 0.0, 1.0) if speed_kmh > 10.0 else 0.0
	if handbrake and speed_kmh > 14.0: slip_amount = maxf(slip_amount, 0.80)
	vis["ex_pt"].emitting = engine_running and (speed_kmh < 40.0 or gas > 0.4); vis["sk_l"].emitting = slip_amount > 0.32; vis["sk_r"].emitting = slip_amount > 0.32
	_wiper_t = (_wiper_t + delta * 3.5) if wipers_on else -1.0; var w_ang: float = (0.45 + sin(_wiper_t) * 0.42) if wipers_on else 0.08
	vis["wp_l"].rotation.z = w_ang; vis["wp_r"].rotation.z = w_ang
	pbr_ref.windshield_mat.set_shader_parameter("speed_norm", clampf(speed_kmh / 160.0, 0.0, 1.0))
	pbr_ref.windshield_mat.set_shader_parameter("wipers_active", 1.0 if wipers_on else 0.0)
	pbr_ref.windshield_mat.set_shader_parameter("wiper_phase", sin(_wiper_t) if wipers_on else -1.0)
	var cvp: SubViewport = vis["cluster_vp"]; var mvp: SubViewport = vis["mirror_vp"]; _mir_t += delta
	if cam_mode == 2 and vis.get("ext_glb") == null:
		if Engine.get_physics_frames() % 5 == 0: cvp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var cui = vis["cluster_ui"]
		cui.kmh = int(speed_kmh); cui.rpm = rpm; cui.max_rpm = max_rpm; cui.gear_str = "R" if gear == -1 else ("N" if gear == 0 else str(gear))
		cui.ind_l = show_l and blink_b; cui.ind_r = show_r and blink_b; cui.light_mode = light_mode; cui.abs_on = abs_active; cui.queue_redraw()
		vis["mir_mat"].albedo_color = Color(0.55, 0.65, 0.85) if night_dim else Color.WHITE
		if _mir_t >= 0.12:
			_mir_t = 0.0; mvp.render_target_update_mode = SubViewport.UPDATE_ONCE
			vis["mirror_cam"].global_position = to_global(Vector3(0.0, 1.38, -1.65)); vis["mirror_cam"].look_at(to_global(Vector3(0.0, 1.24, -30.0)), global_transform.basis.y)
	else: mvp.render_target_update_mode = SubViewport.UPDATE_DISABLED; cvp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if car_audio: car_audio.update_audio(rpm if engine_running else 0.0, _gas_s, speed_kmh, slip_amount, (show_l or show_r) and blink_b, horn_on, max_rpm)
	return speed_kmh

func toggle_lights() -> void:
	if _lcone: _lcone.update_mode((light_mode + 1) % 3)
	light_mode = (light_mode + 1) % 3; lights_on = light_mode > 0
	var e: float = 0.0 if light_mode == 0 else (2.2 if light_mode == 1 else 4.8); var rng: float = 38.0 if light_mode == 1 else 62.0
	vis["head_l"].light_energy = e; vis["head_r"].light_energy = e; vis["head_l"].spot_range = rng; vis["head_r"].spot_range = rng
func toggle_engine() -> void:
	engine_running = not engine_running
	if engine_running and car_audio: car_audio.play_shift()
func toggle_hazard() -> void: hazard_on = not hazard_on
func toggle_wipers() -> void: wipers_on = not wipers_on
func set_horn(on: bool) -> void: horn_on = on
func refuel(amount: float) -> void: fuel = minf(100.0, fuel + amount)
func shift_up() -> void:
	if selector == "D": auto_gear = false; gear = mini(6, gear + 1)
func shift_down() -> void:
	if selector == "D": auto_gear = false; gear = maxi(1, gear - 1)
func set_selector(s: String) -> String:
	if s == selector: return ""
	if (s == "P" or s == "R" or (s == "D" and selector == "R")) and speed_kmh > 5.0: return "PEHLE GAADI ROKO"
	if selector == "P" and _brk_in <= 0.1: return "BRAKE DABA KE SHIFT KARO"
	selector = s
	if s == "D": auto_gear = true; gear = 1
	return ""
func get_telemetry() -> Dictionary:
	return {"kmh": speed_kmh, "rpm": rpm, "max_rpm": max_rpm, "gear": gear, "fuel": fuel, "light_mode": light_mode, "ind_l": ind_left, "ind_r": ind_right, "hazard": hazard_on}

func _use_glb() -> void:
	var glb = vis.get("ext_glb")
	if glb == null or glb.find_child("WheelFrontL", true, false) == null: return
	glb.scale = Vector3.ONE; glb.rotation = Vector3.ZERO; glb.position = Vector3(0, -0.31, 0)
	var names := ["WheelFrontL", "WheelFrontR", "WheelRearL", "WheelRearR"]
	for i in 4:
		var src: Node3D = glb.find_child(names[i], true, false)
		var rim: MeshInstance3D = glb.find_child(names[i] + "Rim", true, false)
		if src == null or rim == null: continue
		var center: Vector3 = _to_root(rim, glb) * rim.mesh.get_aabb().get_center()
		var xf: Transform3D = _to_root(src, glb)
		for old in wheels[i].get_children():
			if old is Node3D: old.visible = false
		src.get_parent().remove_child(src); src.owner = null; wheels[i].add_child(src)
		xf.origin -= center; src.transform = xf

func _to_root(n: Node3D, root_n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY; var p: Node = n
	while p != root_n and p is Node3D: t = (p as Node3D).transform * t; p = p.get_parent()
	return t
