extends VehicleBody3D

signal impact_hit(strength: float, hit_pos: Vector3)

const BikeVisualsClass = preload("res://scripts/BikeVisuals.gd")
const BikeAudioClass = preload("res://scripts/BikeAudio.gd")
const LightConeClass = preload("res://scripts/LightCone.gd")
const SpecClass = preload("res://scripts/VehicleSpec.gd")

var pbr_ref; var vis := {}; var body_root: Node3D; var car_audio; var bv
var front_wheel: VehicleWheel3D; var rear_wheel: VehicleWheel3D; var f_knuckle: Node3D; var r_knuckle: Node3D
var spec_id: String = "SBK"; var spec: Dictionary = SpecClass.get_bike("SBK")
var cam_mode: int = 0; var auto_gear: bool = true; var gear: int = 1; var prev_gear: int = 1
var rpm: float = 1200.0; var max_rpm: float = 13500.0; var speed_kmh: float = 0.0; var fuel: float = 100.0
var engine_running: bool = true; var nos_fuel: float = 100.0; var nos_active: bool = false
var lean_deg: float = 0.0; var light_mode: int = 0; var lights_on: bool = false
var ind_left: bool = false; var ind_right: bool = false; var hazard_on: bool = false
var wipers_on: bool = false; var horn_on: bool = false; var abs_active: bool = false; var slip_amount: float = 0.0
var vehicle_class: String = "BIKE"; var surface_grip_mult: float = 1.0; var tune := {"stage": 0, "susp_h": 0.0, "paint_i": -1}
var _lcone; var _ind_t: float = 0.0; var _nos_pts: CPUParticles3D; var _rev_hold_t: float = 0.0; var _prev_vel := Vector3.ZERO; var _hit_cd: float = 0.0
const GEAR_RATIOS := {1: 3.1, 2: 2.1, 3: 1.5, 4: 1.12, 5: 0.88}

func _ready() -> void:
	collision_layer = 2; collision_mask = 1 | 2; contact_monitor = true; max_contacts_reported = 4
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; center_of_mass = Vector3(0.0, -0.25, 0.0)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(0.56, 0.85, 2.05)
	cs.shape = bs; cs.position = Vector3(0, 0.58, 0); add_child(cs)
	bv = BikeVisualsClass.new(pbr_ref); _build_wheels()
	car_audio = BikeAudioClass.new(); add_child(car_audio); _lcone = LightConeClass.new(); add_child(_lcone)
	apply_spec(spec_id)

func apply_spec(id: String) -> void:
	spec_id = id; spec = SpecClass.get_bike(id); mass = float(spec["mass"]); max_rpm = float(spec["max_rpm"]); vehicle_class = spec["name"]
	if vis.has("w_aos"):
		for ao in vis["w_aos"]:
			if is_instance_valid(ao): ao.queue_free()
	if is_instance_valid(body_root): body_root.queue_free()
	if is_instance_valid(f_knuckle): f_knuckle.queue_free()
	if is_instance_valid(r_knuckle): r_knuckle.queue_free()
	for ch in front_wheel.get_children(): ch.queue_free()
	for ch in rear_wheel.get_children(): ch.queue_free()
	vis = bv.build_bike(self, str(spec.get("model", "superbike"))); body_root = vis["body_root"]
	f_knuckle = bv.attach_bike_wheel(front_wheel, self, front_wheel.position); r_knuckle = bv.attach_bike_wheel(rear_wheel, self, rear_wheel.position)
	_nos_pts = vis["ex_pt"].duplicate(); _nos_pts.position = Vector3(-0.20, 0.55, -0.88); _nos_pts.emitting = false
	var ng := Gradient.new(); ng.set_color(0, Color(0.2, 0.75, 1.0, 0.85)); ng.set_color(1, Color(0.2, 0.75, 1.0, 0.0))
	_nos_pts.color_ramp = ng; body_root.add_child(_nos_pts)
	vis["head_l"].light_energy = 0.0 if light_mode == 0 else (2.4 if light_mode == 1 else 4.6)
	vis["head_l"].spot_range = 38.0 if light_mode == 1 else 60.0
	car_audio.thumper_mode = bool(spec.get("thump", false)); apply_tuning(tune)

func apply_tuning(t: Dictionary) -> void:
	tune = t
	var pi: int = int(t.get("paint_i", -1))
	bv.paint_mat.albedo_color = SpecClass.PAINTS[pi]["col"] if (pi >= 0 and pi < SpecClass.PAINTS.size()) else spec["col"]
	var sh: float = float(t.get("susp_h", 0.0))
	front_wheel.suspension_stiffness = float(spec["susp"]); rear_wheel.suspension_stiffness = float(spec["susp"])
	front_wheel.wheel_rest_length = clampf(0.22 + sh, 0.14, 0.34); rear_wheel.wheel_rest_length = clampf(0.22 + sh, 0.14, 0.34)
	front_wheel.wheel_friction_slip = float(spec["grip"]) * surface_grip_mult + 0.2; rear_wheel.wheel_friction_slip = float(spec["grip"]) * surface_grip_mult

func _build_wheels() -> void:
	for sp in [["F", Vector3(0, 0.34, 0.78), true], ["R", Vector3(0, 0.34, -0.78), false]]:
		var w := VehicleWheel3D.new(); w.name = sp[0]; w.position = sp[1]; w.use_as_steering = sp[2]; w.use_as_traction = not sp[2]
		w.wheel_radius = 0.33; w.wheel_rest_length = 0.22; w.suspension_travel = 0.18; w.suspension_max_force = 3500.0
		w.damping_compression = 2.6; w.damping_relaxation = 3.4; w.wheel_roll_influence = 0.05; add_child(w)
		if sp[2]: front_wheel = w
		else: rear_wheel = w

func _solve_arm(sh: Node3D, tgt: Vector3, ua: MeshInstance3D, fa: MeshInstance3D, hint_local: Vector3) -> void:
	var sp: Vector3 = sh.global_position; var mid: Vector3 = (sp + tgt) * 0.5 + (body_root.global_transform.basis * hint_local)
	ua.global_position = (sp + mid) * 0.5
	if ua.global_position.distance_squared_to(mid) > 0.0001: ua.look_at(mid, body_root.global_transform.basis.y)
	fa.global_position = (mid + tgt) * 0.5
	if fa.global_position.distance_squared_to(tgt) > 0.0001: fa.look_at(tgt, body_root.global_transform.basis.y)

func drive_step(delta: float, steer_in: float, gas: float, brk: float, handbrake: bool) -> float:
	var right := global_transform.basis.x
	apply_torque(-global_transform.basis.z * (right.y * 3800.0 + angular_velocity.dot(global_transform.basis.z) * 420.0))
	speed_kmh = linear_velocity.length() * 3.6; var fwd_vel: float = linear_velocity.dot(global_transform.basis.z)
	steering = move_toward(steering, steer_in * lerpf(0.55, 0.17, clampf(speed_kmh / 140.0, 0.0, 1.0)), delta * (3.8 if absf(steer_in) > 0.05 else 6.2))
	vis["fork_pivot"].rotation.y = steering * 0.85; f_knuckle.rotation.y = steering; vis["helmet"].visible = (cam_mode != 2)
	var lean_target: float = -steer_in * clampf((speed_kmh - 4.0) / 34.0, 0.0, 1.0) * 0.58
	body_root.rotation.z = lerpf(body_root.rotation.z, lean_target, clampf(delta * 7.5, 0.0, 1.0))
	vis["r_torso"].rotation.z = lerpf(vis["r_torso"].rotation.z, lean_target * 0.35, clampf(delta * 7.5, 0.0, 1.0))
	lean_deg = rad_to_deg(absf(body_root.rotation.z))
	_solve_arm(vis["sh_l"], vis["grip_l"].global_position, vis["ua_l"], vis["fa_l"], Vector3(0.08, -0.09, 0.0))
	_solve_arm(vis["sh_r"], vis["grip_r"].global_position, vis["ua_r"], vis["fa_r"], Vector3(-0.08, -0.09, 0.0))
	var ws := [front_wheel, rear_wheel]
	for i in 2:
		var ao: MeshInstance3D = vis["w_aos"][i]; ao.visible = ws[i].is_in_contact()
		if ao.visible: ao.global_position = ws[i].get_contact_point() + ws[i].get_contact_normal() * 0.02; ao.rotation.y = rotation.y
	var can_drive: bool = engine_running and fuel > 0.0
	if nos_active and can_drive and nos_fuel > 0.0 and gas > 0.1: nos_fuel = maxf(0.0, nos_fuel - delta * 24.0)
	else: nos_active = false; nos_fuel = minf(100.0, nos_fuel + delta * 3.5)
	if _nos_pts: _nos_pts.emitting = nos_active
	if brk > 0.25 and absf(fwd_vel) < 0.6: _rev_hold_t += delta
	else: _rev_hold_t = 0.0
	if auto_gear:
		if _rev_hold_t > 0.18 and gear >= 0: gear = -1
		elif gear <= 0 and gas > 0.1: gear = 1
		elif gear > 0:
			if speed_kmh > 36.0 and gear == 1: gear = 2
			elif speed_kmh > 70.0 and gear == 2: gear = 3
			elif speed_kmh > 108.0 and gear == 3: gear = 4
			elif speed_kmh > 148.0 and gear == 4: gear = 5
			elif speed_kmh < 25.0 and gear == 2: gear = 1
			elif speed_kmh < 56.0 and gear == 3: gear = 2
			elif speed_kmh < 92.0 and gear == 4: gear = 3
			elif speed_kmh < 130.0 and gear == 5: gear = 4
	var ratio: float = float(GEAR_RATIOS.get(gear, 0.0)); var stage_m: float = 1.0 + float(tune.get("stage", 0)) * 0.16 + (0.45 if nos_active else 0.0)
	if gear != prev_gear:
		prev_gear = gear
		if car_audio and engine_running: car_audio.play_shift()
	var tgt_rpm: float = clampf(1200.0 + speed_kmh * 62.0 * maxf(0.7, ratio * 0.55) + gas * (max_rpm * 0.22), 1100.0, max_rpm) if engine_running else 0.0
	rpm = move_toward(rpm, tgt_rpm, delta * 6000.0)
	front_wheel.wheel_friction_slip = (float(spec["grip"]) + 0.2) * surface_grip_mult
	rear_wheel.wheel_friction_slip = (1.4 if handbrake else float(spec["grip"])) * surface_grip_mult
	if handbrake: front_wheel.brake = 0.0; rear_wheel.brake = 14.0; engine_force = 0.0
	elif brk > 0.1 and fwd_vel > 1.2 and gear >= 0: engine_force = 0.0; front_wheel.brake = 11.0 * brk; rear_wheel.brake = 5.0 * brk
	elif can_drive and gear == -1 and (brk > 0.1 or (not auto_gear and gas > 0.1)): front_wheel.brake = 0.0; rear_wheel.brake = 0.0; engine_force = -320.0 * (gas if not auto_gear else brk)
	elif can_drive and gear > 0 and gas > 0.1:
		front_wheel.brake = 0.0; rear_wheel.brake = 0.0; engine_force = float(spec["torque"]) * stage_m * ratio * gas
		fuel = maxf(0.0, fuel - gas * delta * 0.025)
		if speed_kmh < 45.0 and gear == 1: apply_torque(-global_transform.basis.x * 165.0 * gas)
	elif speed_kmh < 1.5 and gas < 0.05 and brk < 0.05: engine_force = 0.0; front_wheel.brake = 8.0; rear_wheel.brake = 10.0
	else: engine_force = 0.0; front_wheel.brake = 0.6; rear_wheel.brake = 0.8
	var v_len: float = linear_velocity.length()
	apply_central_force(-linear_velocity * v_len * 0.22 + Vector3(0.0, -v_len * v_len * 0.14, 0.0))
	var accel_local := (linear_velocity - _prev_vel) / maxf(delta, 0.001); _prev_vel = linear_velocity
	body_root.rotation.x = lerpf(body_root.rotation.x, clampf(-accel_local.dot(global_transform.basis.z) * 0.003, -0.06, 0.06), clampf(delta * 8.0, 0.0, 1.0))
	_hit_cd = maxf(0.0, _hit_cd - delta)
	if _hit_cd <= 0.0 and accel_local.length() > 30.0 and (get_contact_count() > 0 or v_len > 3.0):
		_hit_cd = 0.28; impact_hit.emit(clampf((accel_local.length() - 30.0) / 55.0, 0.15, 1.0), to_global(Vector3(0, 0.5, 0.8)))
	bv.brake_mat.emission_energy_multiplier = 3.2 if (brk > 0.1 or handbrake) else 0.45
	_ind_t += delta * 4.5; var blink_b: bool = (int(_ind_t) % 2 == 0); var blink: float = 3.2 if blink_b else 0.0
	var sl: bool = ind_left or hazard_on; var sr: bool = ind_right or hazard_on
	bv.ind_l_mat.emission_energy_multiplier = blink if sl else 0.0; bv.ind_r_mat.emission_energy_multiplier = blink if sr else 0.0
	vis["dash_lbl"].text = "%03d | %s\nLEAN %d°" % [int(speed_kmh), "R" if gear == -1 else ("N" if gear == 0 else str(gear)), int(lean_deg)]
	vis["ex_pt"].emitting = engine_running and (speed_kmh < 35.0 or gas > 0.4)
	slip_amount = clampf(1.0 - minf(front_wheel.get_skidinfo(), rear_wheel.get_skidinfo()), 0.0, 1.0) if speed_kmh > 10.0 else 0.0
	if car_audio: car_audio.update_audio(rpm if engine_running else 0.0, gas, speed_kmh, slip_amount, (sl or sr) and blink_b, horn_on, max_rpm)
	return speed_kmh

func toggle_lights() -> void:
	if _lcone: _lcone.update_mode((light_mode + 1) % 3)
	light_mode = (light_mode + 1) % 3; lights_on = light_mode > 0
	vis["head_l"].light_energy = 0.0 if light_mode == 0 else (2.4 if light_mode == 1 else 4.6); vis["head_l"].spot_range = 38.0 if light_mode == 1 else 60.0
func toggle_engine() -> void:
	engine_running = not engine_running
	if engine_running and car_audio: car_audio.play_shift()
func toggle_hazard() -> void: hazard_on = not hazard_on
func toggle_wipers() -> void: wipers_on = not wipers_on
func set_horn(on: bool) -> void: horn_on = on
func refuel(amount: float) -> void: fuel = minf(100.0, fuel + amount)
func shift_up() -> void: auto_gear = false; gear = mini(5, gear + 1)
func shift_down() -> void: auto_gear = false; gear = maxi(-1, gear - 1)
func get_telemetry() -> Dictionary:
	return {"kmh": speed_kmh, "rpm": rpm, "max_rpm": max_rpm, "gear": gear, "fuel": fuel, "light_mode": light_mode, "ind_l": ind_left, "ind_r": ind_right, "hazard": hazard_on}
