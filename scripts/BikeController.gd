extends VehicleBody3D

const CarAudioClass = preload("res://scripts/CarAudio.gd")
var pbr_ref; var body_root: Node3D; var fork_pivot: Node3D; var dash_lbl: Label3D
var head_l: SpotLight3D; var brake_mat: StandardMaterial3D; var ind_l_mat: StandardMaterial3D; var ind_r_mat: StandardMaterial3D
var rear_wheel: VehicleWheel3D; var car_audio
var cam_mode: int = 0; var auto_gear: bool = true; var gear: int = 1; var prev_gear: int = 1
var rpm: float = 1200.0; var max_rpm: float = 11500.0; var speed_kmh: float = 0.0; var fuel: float = 100.0
var light_mode: int = 0; var lights_on: bool = false; var ind_left: bool = false; var ind_right: bool = false
var hazard_on: bool = false; var wipers_on: bool = false; var horn_on: bool = false
var abs_active: bool = false; var slip_amount: float = 0.0; var vehicle_class: String = "BIKE"
var _ind_t: float = 0.0
const GEAR_RATIOS := {1: 3.1, 2: 2.1, 3: 1.5, 4: 1.12, 5: 0.88}

func _ready() -> void:
    collision_layer = 2; collision_mask = 1 | 2
    mass = 240.0; center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; center_of_mass = Vector3(0.0, -0.25, 0.0)
    var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(0.56, 0.85, 2.05)
    cs.shape = bs; cs.position = Vector3(0, 0.58, 0); add_child(cs)
    _build_bike_visuals(); _build_wheels()
    car_audio = CarAudioClass.new(); add_child(car_audio)

func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat; mi.position = pos; mi.rotation_degrees = rot
    parent.add_child(mi); return mi
func _box(p: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var bm := BoxMesh.new(); bm.size = sz; return _part(p, bm, pos, mat, rot)
func _cyl(p: Node3D, r1: float, r2: float, h: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var cm := CylinderMesh.new(); cm.top_radius = r1; cm.bottom_radius = r2; cm.height = h; return _part(p, cm, pos, mat, rot)

func _build_bike_visuals() -> void:
    body_root = Node3D.new(); add_child(body_root)
    var paint := StandardMaterial3D.new(); paint.albedo_color = Color(0.82, 0.10, 0.14); paint.metallic = 0.8; paint.roughness = 0.18; paint.clearcoat_enabled = true
    var dark := StandardMaterial3D.new(); dark.albedo_color = Color(0.08, 0.08, 0.10); dark.roughness = 0.75
    var chrome := pbr_ref.brushed_alum; var glass := pbr_ref.windshield_mat
    _box(body_root, Vector3(0.36, 0.40, 0.68), Vector3(0, 0.46, 0.0), dark)
    _box(body_root, Vector3(0.42, 0.26, 0.62), Vector3(0, 0.80, 0.24), paint, Vector3(12, 0, 0))
    _box(body_root, Vector3(0.32, 0.14, 0.72), Vector3(0, 0.72, -0.35), dark, Vector3(-6, 0, 0))
    _box(body_root, Vector3(0.30, 0.16, 0.56), Vector3(0, 0.80, -0.78), paint, Vector3(-18, 0, 0))
    _box(body_root, Vector3(0.44, 0.34, 0.48), Vector3(0, 0.74, 0.62), paint, Vector3(24, 0, 0))
    _box(body_root, Vector3(0.34, 0.24, 0.06), Vector3(0, 1.02, 0.68), glass, Vector3(-35, 0, 0))
    _cyl(body_root, 0.045, 0.055, 0.72, Vector3(0.22, 0.34, -0.52), chrome, Vector3(78, 0, 0))
    _cyl(body_root, 0.045, 0.055, 0.72, Vector3(-0.22, 0.34, -0.52), chrome, Vector3(78, 0, 0))
    fork_pivot = Node3D.new(); fork_pivot.position = Vector3(0, 0.78, 0.64); body_root.add_child(fork_pivot)
    _cyl(fork_pivot, 0.028, 0.028, 0.68, Vector3(0.11, -0.22, 0.12), chrome, Vector3(-22, 0, 0))
    _cyl(fork_pivot, 0.028, 0.028, 0.68, Vector3(-0.11, -0.22, 0.12), chrome, Vector3(-22, 0, 0))
    _cyl(fork_pivot, 0.018, 0.018, 0.68, Vector3(0, 0.16, -0.02), dark, Vector3(0, 0, 90))
    _box(fork_pivot, Vector3(0.18, 0.10, 0.04), Vector3(0, 0.16, 0.06), dark, Vector3(-28, 0, 0))
    dash_lbl = Label3D.new(); dash_lbl.text = "000\n1"; dash_lbl.font_size = 24; dash_lbl.pixel_size = 0.0022
    dash_lbl.modulate = Color(0.35, 0.92, 1.0); dash_lbl.position = Vector3(0, 0.17, 0.03); dash_lbl.rotation_degrees = Vector3(28, 180, 0); fork_pivot.add_child(dash_lbl)
    var hl_m := StandardMaterial3D.new(); hl_m.albedo_color = Color(0.96, 0.98, 1.0); hl_m.emission_enabled = true; hl_m.emission = Color(0.92, 0.96, 1.0); hl_m.emission_energy_multiplier = 1.8
    _box(body_root, Vector3(0.24, 0.10, 0.08), Vector3(0, 0.78, 0.86), hl_m)
    head_l = SpotLight3D.new(); head_l.position = Vector3(0, 0.78, 0.92); head_l.rotation_degrees = Vector3(-4, 180, 0); head_l.spot_range = 42.0; head_l.spot_angle = 32.0; head_l.light_energy = 0.0; body_root.add_child(head_l)
    brake_mat = StandardMaterial3D.new(); brake_mat.albedo_color = Color(0.68, 0.04, 0.04); brake_mat.emission_enabled = true; brake_mat.emission = Color(1.0, 0.08, 0.06); brake_mat.emission_energy_multiplier = 0.45
    _box(body_root, Vector3(0.20, 0.07, 0.06), Vector3(0, 0.84, -1.04), brake_mat)
    ind_l_mat = StandardMaterial3D.new(); ind_l_mat.albedo_color = Color(0.55, 0.32, 0.02); ind_l_mat.emission_enabled = true; ind_l_mat.emission = Color(1.0, 0.52, 0.0); ind_l_mat.emission_energy_multiplier = 0.0
    ind_r_mat = ind_l_mat.duplicate(); _box(body_root, Vector3(0.08, 0.05, 0.06), Vector3(0.16, 0.78, -1.00), ind_l_mat); _box(body_root, Vector3(0.08, 0.05, 0.06), Vector3(-0.16, 0.78, -1.00), ind_r_mat)

func _build_wheels() -> void:
    for sp in [["F", Vector3(0, 0.34, 0.78), true], ["R", Vector3(0, 0.34, -0.78), false]]:
        var w := VehicleWheel3D.new(); w.name = sp[0]; w.position = sp[1]; w.use_as_steering = sp[2]; w.use_as_traction = not sp[2]
        w.wheel_radius = 0.33; w.wheel_rest_length = 0.22; w.suspension_travel = 0.18; w.suspension_stiffness = 48.0; w.suspension_max_force = 3500.0
        w.damping_compression = 2.6; w.damping_relaxation = 3.4; w.wheel_roll_influence = 0.05; w.wheel_friction_slip = 4.6 if sp[2] else 4.2
        _cyl(w, 0.33, 0.33, 0.15, Vector3.ZERO, pbr_ref.tire_rubber, Vector3(0, 0, 90))
        _cyl(w, 0.20, 0.20, 0.16, Vector3.ZERO, pbr_ref.brushed_alum, Vector3(0, 0, 90))
        add_child(w); if not sp[2]: rear_wheel = w

func drive_step(delta: float, steer_in: float, gas: float, brk: float, handbrake: bool) -> float:
    var right := global_transform.basis.x; apply_torque(-global_transform.basis.z * (right.y * 3600.0 + angular_velocity.dot(global_transform.basis.z) * 380.0))
    speed_kmh = linear_velocity.length() * 3.6; var fwd_vel: float = linear_velocity.dot(global_transform.basis.z)
    steering = move_toward(steering, steer_in * lerpf(0.55, 0.18, clampf(speed_kmh / 140.0, 0.0, 1.0)), delta * 4.5)
    fork_pivot.rotation.y = steering * 0.85
    body_root.rotation.z = lerpf(body_root.rotation.z, -steer_in * clampf(speed_kmh / 32.0, 0.0, 1.0) * 0.56, clampf(delta * 7.5, 0.0, 1.0))
    if auto_gear:
        if brk > 0.1 and fwd_vel < 1.0: gear = -1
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
    var ratio: float = float(GEAR_RATIOS.get(gear, 0.0))
    if gear != prev_gear: prev_gear = gear; if car_audio: car_audio.play_shift()
    rpm = move_toward(rpm, clampf(1200.0 + speed_kmh * 62.0 * maxf(0.7, ratio * 0.55) + gas * 2200.0, 1100.0, max_rpm), delta * 6000.0)
    rear_wheel.wheel_friction_slip = 1.4 if handbrake else 4.2
    if handbrake: engine_force = 0.0; brake = 14.0
    elif brk > 0.1 and fwd_vel > 1.2 and gear >= 0: engine_force = 0.0; brake = 14.0 * brk
    elif gear == -1 and (brk > 0.1 or (not auto_gear and gas > 0.1)): engine_force = -320.0 * (gas if not auto_gear else brk); brake = 0.0
    elif gear > 0 and gas > 0.1 and fuel > 0.0:
        engine_force = 390.0 * ratio * gas; brake = 0.0; fuel = maxf(0.0, fuel - gas * delta * 0.025)
        if speed_kmh < 45.0 and gear == 1: apply_torque(-global_transform.basis.x * 180.0 * gas)
    else: engine_force = 0.0; brake = 1.2
    brake_mat.emission_energy_multiplier = 3.2 if (brk > 0.1 or handbrake) else 0.45
    _ind_t += delta * 4.5; var blink_b: bool = (int(_ind_t) % 2 == 0); var blink: float = 3.2 if blink_b else 0.0
    var sl: bool = ind_left or hazard_on; var sr: bool = ind_right or hazard_on
    ind_l_mat.emission_energy_multiplier = blink if sl else 0.0; ind_r_mat.emission_energy_multiplier = blink if sr else 0.0
    dash_lbl.text = "%03d\n%s" % [int(speed_kmh), "R" if gear == -1 else ("N" if gear == 0 else str(gear))]
    slip_amount = clampf((absf(linear_velocity.dot(global_transform.basis.x)) - 4.0) / 8.0, 0.0, 1.0)
    if car_audio: car_audio.update_audio(rpm * 0.62, gas, speed_kmh, slip_amount, (sl or sr) and blink_b, horn_on)
    return speed_kmh

func toggle_lights() -> void:
    light_mode = (light_mode + 1) % 3; lights_on = light_mode > 0
    head_l.light_energy = 0.0 if light_mode == 0 else (2.4 if light_mode == 1 else 4.6)
    head_l.spot_range = 38.0 if light_mode == 1 else 60.0
func toggle_hazard() -> void: hazard_on = not hazard_on
func toggle_wipers() -> void: wipers_on = not wipers_on
func set_horn(on: bool) -> void: horn_on = on
func refuel(amount: float) -> void: fuel = minf(100.0, fuel + amount)
func shift_up() -> void: auto_gear = false; gear = mini(5, gear + 1)
func shift_down() -> void: auto_gear = false; gear = maxi(-1, gear - 1)
func get_telemetry() -> Dictionary: return {"kmh": speed_kmh, "rpm": rpm, "max_rpm": max_rpm, "gear": gear, "fuel": fuel, "light_mode": light_mode, "ind_l": ind_left, "ind_r": ind_right, "hazard": hazard_on}
