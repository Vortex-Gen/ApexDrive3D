extends VehicleBody3D

const CarVisualsClass = preload("res://scripts/CarVisuals.gd")

var pbr_ref
var vis := {}
var rear_wheels: Array[VehicleWheel3D] = []
var cam_mode := 0
var auto_gear := true
var gear := 1
var rpm := 900.0
var lights_on := false
var ind_left := false
var ind_right := false
var _ind_t := 0.0
var _prev_vel := Vector3.ZERO

const GEAR_RATIOS := {1: 3.3, 2: 2.15, 3: 1.48, 4: 1.08, 5: 0.82}

func _ready() -> void:
    mass = 1250.0
    center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
    center_of_mass = Vector3(0.0, -0.35, 0.15)
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = Vector3(1.90, 0.72, 4.42)
    cs.shape = bs
    cs.position = Vector3(0, 0.56, 0)
    add_child(cs)

    var cv = CarVisualsClass.new(pbr_ref)
    vis = cv.build_sedan(self)
    _build_wheels(cv)

func _build_wheels(cv) -> void:
    var specs := [
        ["FL", Vector3(0.91, 0.36, 1.38), true, 4.3],
        ["FR", Vector3(-0.91, 0.36, 1.38), true, 4.3],
        ["RL", Vector3(0.91, 0.36, -1.36), false, 3.85],
        ["RR", Vector3(-0.91, 0.36, -1.36), false, 3.85],
    ]
    for sp in specs:
        var w := VehicleWheel3D.new()
        w.name = sp[0]
        w.position = sp[1]
        w.use_as_steering = sp[2]
        w.use_as_traction = true
        w.wheel_radius = 0.36
        w.wheel_rest_length = 0.26
        w.suspension_travel = 0.20
        w.suspension_stiffness = 46.0
        w.suspension_max_force = 8500.0
        w.damping_compression = 2.5
        w.damping_relaxation = 3.3
        w.wheel_roll_influence = 0.10
        w.wheel_friction_slip = sp[3]
        cv.attach_wheel_visual(w)
        add_child(w)
        if not sp[2]:
            rear_wheels.append(w)

func drive_step(delta: float, steer_in: float, gas: float, brk: float, handbrake: bool) -> float:
    var kmh := linear_velocity.length() * 3.6
    var fwd_vel := linear_velocity.dot(global_transform.basis.z)
    var max_steer := lerpf(0.50, 0.16, clampf(kmh / 130.0, 0.0, 1.0))
    steering = move_toward(steering, steer_in * max_steer, delta * 3.8)
    var sw: Node3D = vis["steer_wheel"]
    sw.rotation.z = -steering * 2.4

    if auto_gear:
        if brk > 0.1 and fwd_vel < 1.0:
            gear = -1
        elif gear <= 0 and gas > 0.1:
            gear = 1
        elif gear > 0:
            if kmh > 32.0 and gear == 1: gear = 2
            elif kmh > 62.0 and gear == 2: gear = 3
            elif kmh > 96.0 and gear == 3: gear = 4
            elif kmh > 135.0 and gear == 4: gear = 5
            elif kmh < 22.0 and gear == 2: gear = 1
            elif kmh < 50.0 and gear == 3: gear = 2
            elif kmh < 82.0 and gear == 4: gear = 3
            elif kmh < 120.0 and gear == 5: gear = 4

    var ratio := float(GEAR_RATIOS.get(gear, 0.0))
    var target_rpm := clampf(900.0 + kmh * 45.0 * maxf(0.7, ratio * 0.6) + gas * 1400.0, 850.0, 7200.0)
    rpm = move_toward(rpm, target_rpm, delta * 4500.0)

    for rw in rear_wheels:
        rw.wheel_friction_slip = 1.15 if handbrake else 3.85

    if handbrake:
        engine_force = 0.0
        brake = 38.0
    elif brk > 0.1 and fwd_vel > 1.5 and gear >= 0:
        engine_force = 0.0
        brake = 36.0 * brk
    elif gear == -1 and (brk > 0.1 or (not auto_gear and gas > 0.1)):
        engine_force = -2400.0 * (gas if not auto_gear else brk)
        brake = 0.0
    elif gear > 0 and gas > 0.1:
        engine_force = 1380.0 * ratio * gas
        brake = 0.0
    elif gear != 0 and kmh < 2.0 and absf(global_transform.basis.z.y) > 0.04:
        engine_force = 0.0
        brake = 24.0
    else:
        engine_force = 0.0
        brake = 2.5

    var accel_local := (linear_velocity - _prev_vel) / maxf(delta, 0.001)
    _prev_vel = linear_velocity
    var pitch_t := clampf(-accel_local.dot(global_transform.basis.z) * 0.0025, -0.045, 0.045)
    var roll_t := clampf(steering * clampf(kmh / 55.0, 0.0, 1.0) * 0.065, -0.05, 0.05)
    var br: Node3D = vis["body_root"]
    br.rotation.x = lerpf(br.rotation.x, pitch_t, clampf(delta * 8.0, 0.0, 1.0))
    br.rotation.z = lerpf(br.rotation.z, roll_t, clampf(delta * 8.0, 0.0, 1.0))

    vis["brake_mat"].emission_energy_multiplier = 3.4 if (brk > 0.1 or handbrake) else 0.45
    vis["rev_mat"].emission_energy_multiplier = 2.6 if gear == -1 else 0.0
    _ind_t += delta * 4.5
    var blink := 3.2 if int(_ind_t) % 2 == 0 else 0.0
    vis["ind_l_mat"].emission_energy_multiplier = blink if ind_left else 0.0
    vis["ind_r_mat"].emission_energy_multiplier = blink if ind_right else 0.0
    var g_ch := "R" if gear == -1 else ("N" if gear == 0 else str(gear))
    vis["dash_lbl"].text = "%03d\n%s" % [int(kmh), g_ch]
    return kmh

func toggle_lights() -> void:
    lights_on = not lights_on
    var e := 3.8 if lights_on else 0.0
    vis["head_l"].light_energy = e
    vis["head_r"].light_energy = e

func shift_up() -> void:
    auto_gear = false
    gear = mini(5, gear + 1)

func shift_down() -> void:
    auto_gear = false
    gear = maxi(-1, gear - 1)
