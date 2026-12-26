extends VehicleBody3D

var wheel_nodes: Array[VehicleWheel3D] = []
var rear_wheels: Array[VehicleWheel3D] = []
var steering_wheel: MeshInstance3D
var head_l: SpotLight3D
var head_r: SpotLight3D
var brake_mat: StandardMaterial3D
var ind_l_mat: StandardMaterial3D
var ind_r_mat: StandardMaterial3D

var cam_mode := 0 # 0=Chase, 1=Hood, 2=Cockpit
var auto_gear := true
var gear := 1 # -1=R, 0=N, 1..5
var rpm := 900.0
var lights_on := false
var ind_left := false
var ind_right := false
var _ind_t := 0.0

const GEAR_RATIOS := {1: 3.3, 2: 2.15, 3: 1.48, 4: 1.08, 5: 0.82}

func _ready() -> void:
    mass = 1250.0
    center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
    center_of_mass = Vector3(0.0, -0.35, 0.15)
    _build_chassis()
    _build_wheels()
    _build_lights()

func _make_box(sz: Vector3, pos: Vector3, col: Color, metal: float = 0.4, rough: float = 0.28, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = sz
    var m := StandardMaterial3D.new()
    m.albedo_color = col
    m.metallic = metal
    m.roughness = rough
    bm.material = m
    mi.mesh = bm
    mi.position = pos
    mi.rotation_degrees = rot
    add_child(mi)
    return mi

func _build_chassis() -> void:
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = Vector3(1.88, 0.68, 4.35)
    cs.shape = bs
    cs.position = Vector3(0, 0.56, 0)
    add_child(cs)

    var paint := Color(0.05, 0.65, 0.96)
    var dark := Color(0.07, 0.08, 0.11)
    var glass := Color(0.10, 0.16, 0.22)
    # Main body + sloped hood + side skirts + rear diffuser
    _make_box(Vector3(1.88, 0.46, 4.35), Vector3(0, 0.45, 0.0), paint, 0.72, 0.22)
    _make_box(Vector3(1.74, 0.18, 1.55), Vector3(0, 0.68, 1.32), paint, 0.72, 0.22, Vector3(4.5, 0, 0))
    _make_box(Vector3(1.52, 0.42, 1.85), Vector3(0, 0.88, -0.22), glass, 0.2, 0.08)
    _make_box(Vector3(1.42, 0.08, 1.25), Vector3(0, 1.09, -0.28), paint, 0.72, 0.22)
    # Front splitter & Rear Spoiler
    _make_box(Vector3(1.94, 0.10, 0.42), Vector3(0, 0.24, 2.12), dark, 0.3, 0.6)
    _make_box(Vector3(1.82, 0.06, 0.36), Vector3(0, 0.98, -2.02), dark, 0.5, 0.3)
    _make_box(Vector3(0.08, 0.28, 0.18), Vector3(0.62, 0.82, -2.0), dark, 0.5, 0.3)
    _make_box(Vector3(0.08, 0.28, 0.18), Vector3(-0.62, 0.82, -2.0), dark, 0.5, 0.3)
    # Side Mirrors
    _make_box(Vector3(0.24, 0.12, 0.16), Vector3(1.04, 0.76, 0.55), paint, 0.7, 0.2)
    _make_box(Vector3(0.24, 0.12, 0.16), Vector3(-1.04, 0.76, 0.55), paint, 0.7, 0.2)
    # Cockpit Steering Wheel
    steering_wheel = MeshInstance3D.new()
    var swm := TorusMesh.new()
    swm.inner_radius = 0.12
    swm.outer_radius = 0.16
    var swmat := StandardMaterial3D.new()
    swmat.albedo_color = Color(0.12, 0.12, 0.14)
    swm.material = swmat
    steering_wheel.mesh = swm
    steering_wheel.position = Vector3(0.36, 0.78, 0.42)
    steering_wheel.rotation_degrees = Vector3(72, 0, 0)
    add_child(steering_wheel)

func _build_wheels() -> void:
    var specs := [
        ["FL", Vector3(0.94, 0.36, 1.38), true, 4.2],
        ["FR", Vector3(-0.94, 0.36, 1.38), true, 4.2],
        ["RL", Vector3(0.94, 0.36, -1.36), false, 3.8],
        ["RR", Vector3(-0.94, 0.36, -1.36), false, 3.8],
    ]
    for sp in specs:
        var w := VehicleWheel3D.new()
        w.name = sp[0]
        w.position = sp[1]
        w.use_as_steering = sp[2]
        w.use_as_traction = true
        w.wheel_radius = 0.36
        w.wheel_rest_length = 0.28
        w.suspension_travel = 0.22
        w.suspension_stiffness = 44.0
        w.suspension_max_force = 8000.0
        w.damping_compression = 2.4
        w.damping_relaxation = 3.2
        w.wheel_roll_influence = 0.10
        w.wheel_friction_slip = sp[3]

        var tire := MeshInstance3D.new()
        var cy := CylinderMesh.new()
        cy.top_radius = 0.36
        cy.bottom_radius = 0.36
        cy.height = 0.26
        var tmat := StandardMaterial3D.new()
        tmat.albedo_color = Color(0.08, 0.08, 0.09)
        tmat.roughness = 0.8
        cy.material = tmat
        tire.mesh = cy
        tire.rotation_degrees = Vector3(0, 0, 90)
        w.add_child(tire)

        var rim := MeshInstance3D.new()
        var rcy := CylinderMesh.new()
        rcy.top_radius = 0.22
        rcy.bottom_radius = 0.22
        rcy.height = 0.27
        var rmat := StandardMaterial3D.new()
        rmat.albedo_color = Color(0.78, 0.82, 0.88)
        rmat.metallic = 0.9
        rmat.roughness = 0.2
        rcy.material = rmat
        rim.mesh = rcy
        rim.rotation_degrees = Vector3(0, 0, 90)
        w.add_child(rim)

        add_child(w)
        wheel_nodes.append(w)
        if not sp[2]:
            rear_wheels.append(w)

func _build_lights() -> void:
    var hl_mat := StandardMaterial3D.new()
    hl_mat.albedo_color = Color(0.95, 0.98, 1.0)
    hl_mat.emission_enabled = true
    hl_mat.emission = Color(0.85, 0.95, 1.0)
    hl_mat.emission_energy_multiplier = 2.5
    for sx in [0.64, -0.64]:
        var hl := MeshInstance3D.new()
        var bm := BoxMesh.new()
        bm.size = Vector3(0.32, 0.11, 0.08)
        bm.material = hl_mat
        hl.mesh = bm
        hl.position = Vector3(sx, 0.52, 2.16)
        add_child(hl)

    head_l = SpotLight3D.new()
    head_l.position = Vector3(0.64, 0.55, 2.2)
    head_l.rotation_degrees = Vector3(-4, 180, 0)
    head_l.spot_range = 45.0
    head_l.spot_angle = 32.0
    head_l.light_energy = 0.0
    add_child(head_l)

    head_r = SpotLight3D.new()
    head_r.position = Vector3(-0.64, 0.55, 2.2)
    head_r.rotation_degrees = Vector3(-4, 180, 0)
    head_r.spot_range = 45.0
    head_r.spot_angle = 32.0
    head_r.light_energy = 0.0
    add_child(head_r)

    brake_mat = StandardMaterial3D.new()
    brake_mat.albedo_color = Color(0.7, 0.05, 0.05)
    brake_mat.emission_enabled = true
    brake_mat.emission = Color(1.0, 0.1, 0.1)
    brake_mat.emission_energy_multiplier = 0.4
    for sx in [0.62, -0.62]:
        var tl := MeshInstance3D.new()
        var bm := BoxMesh.new()
        bm.size = Vector3(0.38, 0.11, 0.08)
        bm.material = brake_mat
        tl.mesh = bm
        tl.position = Vector3(sx, 0.54, -2.16)
        add_child(tl)

    ind_l_mat = StandardMaterial3D.new()
    ind_l_mat.albedo_color = Color(0.6, 0.35, 0.0)
    ind_l_mat.emission_enabled = true
    ind_l_mat.emission = Color(1.0, 0.55, 0.0)
    ind_l_mat.emission_energy_multiplier = 0.0
    ind_r_mat = ind_l_mat.duplicate()
    for z_p in [2.14, -2.14]:
        var il := MeshInstance3D.new()
        var ibm := BoxMesh.new()
        ibm.size = Vector3(0.14, 0.09, 0.08)
        ibm.material = ind_l_mat
        il.mesh = ibm
        il.position = Vector3(0.84, 0.52, z_p)
        add_child(il)

        var ir := MeshInstance3D.new()
        var rbm := BoxMesh.new()
        rbm.size = Vector3(0.14, 0.09, 0.08)
        rbm.material = ind_r_mat
        ir.mesh = rbm
        ir.position = Vector3(-0.84, 0.52, z_p)
        add_child(ir)

func drive_step(delta: float, steer_in: float, gas: float, brk: float, handbrake: bool) -> float:
    var kmh := linear_velocity.length() * 3.6
    var fwd_vel := linear_velocity.dot(global_transform.basis.z)
    var max_steer := lerpf(0.50, 0.16, clampf(kmh / 130.0, 0.0, 1.0))
    steering = move_toward(steering, steer_in * max_steer, delta * 3.8)
    if steering_wheel:
        steering_wheel.rotation.z = -steering * 2.2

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
        rw.wheel_friction_slip = 1.15 if handbrake else 3.8

    if handbrake:
        engine_force = 0.0
        brake = 38.0
    elif brk > 0.1 and fwd_vel > 1.5 and gear >= 0:
        engine_force = 0.0
        brake = 36.0 * brk
    elif gear == -1 and (brk > 0.1 or (not auto_gear and gas > 0.1)):
        var rev_p := gas if not auto_gear else brk
        engine_force = -2400.0 * rev_p
        brake = 0.0
    elif gear > 0 and gas > 0.1:
        var torque := 1350.0 * ratio
        engine_force = torque * gas
        brake = 0.0
    elif gear != 0 and kmh < 2.0 and absf(global_transform.basis.z.y) > 0.04:
        # Real Hill-Hold Assist on slopes!
        engine_force = 0.0
        brake = 24.0
    else:
        engine_force = 0.0
        brake = 2.5

    brake_mat.emission_energy_multiplier = 3.2 if (brk > 0.1 or handbrake) else 0.4
    _ind_t += delta * 4.5
    var blink := 3.5 if int(_ind_t) % 2 == 0 else 0.0
    ind_l_mat.emission_energy_multiplier = blink if ind_left else 0.0
    ind_r_mat.emission_energy_multiplier = blink if ind_right else 0.0
    return kmh

func toggle_lights() -> void:
    lights_on = not lights_on
    var e := 4.5 if lights_on else 0.0
    head_l.light_energy = e
    head_r.light_energy = e

func shift_up() -> void:
    auto_gear = false
    gear = mini(5, gear + 1)

func shift_down() -> void:
    auto_gear = false
    gear = maxi(-1, gear - 1)
