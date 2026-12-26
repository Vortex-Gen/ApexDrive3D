extends Node3D

var car: VehicleBody3D
var cam: Camera3D
var speed_lbl: Label
var touches := {}
var btn_rects := {}

func _ready() -> void:
    _setup_env()
    _setup_ground()
    _setup_car()
    _setup_hud()

func _setup_env() -> void:
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, 35, 0)
    sun.shadow_enabled = true
    add_child(sun)

    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.14, 0.36, 0.72)
    sky_mat.sky_horizon_color = Color(0.65, 0.80, 0.95)
    var sky := Sky.new()
    sky.sky_material = sky_mat
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    var we := WorldEnvironment.new()
    we.environment = env
    add_child(we)

func _setup_ground() -> void:
    var sb := StaticBody3D.new()
    var cs := CollisionShape3D.new()
    var bshape := BoxShape3D.new()
    bshape.size = Vector3(260, 1, 260)
    cs.shape = bshape
    cs.position = Vector3(0, -0.5, 0)
    sb.add_child(cs)

    var mi := MeshInstance3D.new()
    var pm := PlaneMesh.new()
    pm.size = Vector2(260, 260)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.16, 0.17, 0.20)
    pm.material = mat
    mi.mesh = pm
    sb.add_child(mi)
    add_child(sb)

    for z in range(-100, 105, 14):
        var line := MeshInstance3D.new()
        var bm := BoxMesh.new()
        bm.size = Vector3(0.4, 0.02, 5.0)
        var lm := StandardMaterial3D.new()
        lm.albedo_color = Color(0.95, 0.82, 0.15)
        bm.material = lm
        line.mesh = bm
        line.position = Vector3(0, 0.01, z)
        add_child(line)

    for i in range(8):
        var cone := MeshInstance3D.new()
        var cm := CylinderMesh.new()
        cm.top_radius = 0.08
        cm.bottom_radius = 0.35
        cm.height = 0.8
        var cmat := StandardMaterial3D.new()
        cmat.albedo_color = Color(1.0, 0.35, 0.05)
        cm.material = cmat
        cone.mesh = cm
        cone.position = Vector3(-7.0 if i % 2 == 0 else 7.0, 0.4, 18.0 + i * 12.0)
        add_child(cone)

func _setup_car() -> void:
    car = VehicleBody3D.new()
    car.position = Vector3(0, 1.0, 0)
    car.mass = 1200.0

    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = Vector3(1.8, 0.7, 4.2)
    cs.shape = bs
    cs.position = Vector3(0, 0.55, 0)
    car.add_child(cs)

    var body_m := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(1.8, 0.65, 4.2)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.05, 0.72, 0.98)
    mat.metallic = 0.5
    mat.roughness = 0.25
    bm.material = mat
    body_m.mesh = bm
    body_m.position = Vector3(0, 0.5, 0)
    car.add_child(body_m)

    var cabin := MeshInstance3D.new()
    var cm := BoxMesh.new()
    cm.size = Vector3(1.45, 0.5, 2.0)
    var cmat := StandardMaterial3D.new()
    cmat.albedo_color = Color(0.08, 0.12, 0.18)
    cm.material = cmat
    cabin.mesh = cm
    cabin.position = Vector3(0, 1.05, -0.2)
    car.add_child(cabin)

    var wheel_specs := [
        ["FL", Vector3(0.95, 0.35, 1.35), true],
        ["FR", Vector3(-0.95, 0.35, 1.35), true],
        ["RL", Vector3(0.95, 0.35, -1.35), false],
        ["RR", Vector3(-0.95, 0.35, -1.35), false],
    ]
    for ws in wheel_specs:
        var w := VehicleWheel3D.new()
        w.name = ws[0]
        w.position = ws[1]
        w.use_as_steering = ws[2]
        w.use_as_traction = true
        w.wheel_radius = 0.38
        w.suspension_rest_length = 0.22
        w.suspension_stiffness = 45.0
        w.damping_compression = 0.85
        w.damping_relaxation = 0.88
        w.wheel_friction_slip = 3.5

        var wm := MeshInstance3D.new()
        var cyl := CylinderMesh.new()
        cyl.top_radius = 0.38
        cyl.bottom_radius = 0.38
        cyl.height = 0.28
        var wmat := StandardMaterial3D.new()
        wmat.albedo_color = Color(0.1, 0.1, 0.12)
        cyl.material = wmat
        wm.mesh = cyl
        wm.rotation_degrees = Vector3(0, 0, 90)
        w.add_child(wm)
        car.add_child(w)

    add_child(car)
    cam = Camera3D.new()
    cam.position = Vector3(0, 4.2, -7.5)
    cam.current = true
    add_child(cam)

func _setup_hud() -> void:
    var cl := CanvasLayer.new()
    add_child(cl)
    var vp := get_viewport().get_visible_rect().size

    speed_lbl = Label.new()
    speed_lbl.position = Vector2(36, 22)
    speed_lbl.add_theme_font_size_override("font_size", 28)
    speed_lbl.text = "APEXDRIVE 3D  |  0 KM/H"
    cl.add_child(speed_lbl)

    btn_rects = {
        "left": Rect2(44, vp.y - 160, 120, 120),
        "right": Rect2(184, vp.y - 160, 120, 120),
        "brake": Rect2(vp.x - 320, vp.y - 160, 125, 120),
        "gas": Rect2(vp.x - 175, vp.y - 195, 135, 155),
    }
    var labels := {"left": "<", "right": ">", "brake": "BRAKE", "gas": "GAS"}
    for k in btn_rects:
        var r: Rect2 = btn_rects[k]
        var p := Panel.new()
        p.position = r.position
        p.size = r.size
        p.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var lb := Label.new()
        lb.text = labels[k]
        lb.size = r.size
        lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        lb.add_theme_font_size_override("font_size", 24)
        p.add_child(lb)
        cl.add_child(p)

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            touches[event.index] = event.position
        else:
            touches.erase(event.index)
    elif event is InputEventScreenDrag:
        touches[event.index] = event.position

func _btn_held(key: String) -> bool:
    var r: Rect2 = btn_rects[key]
    for p in touches.values():
        if r.has_point(p):
            return true
    return false

func _physics_process(delta: float) -> void:
    var steer := 0.0
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or _btn_held("left"):
        steer += 1.0
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or _btn_held("right"):
        steer -= 1.0

    var gas := 1.0 if (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or _btn_held("gas")) else 0.0
    var brk := 1.0 if (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or _btn_held("brake")) else 0.0

    car.steering = move_toward(car.steering, steer * 0.48, delta * 3.5)
    var kmh := car.linear_velocity.length() * 3.6
    if gas > 0.0:
        car.engine_force = 2600.0
        car.brake = 0.0
    elif brk > 0.0:
        if kmh > 4.0 and car.linear_velocity.dot(car.global_transform.basis.z) > 0.5:
            car.engine_force = 0.0
            car.brake = 60.0
        else:
            car.engine_force = -1400.0
            car.brake = 0.0
    else:
        car.engine_force = 0.0
        car.brake = 4.0

    speed_lbl.text = "APEXDRIVE 3D  |  %d KM/H" % int(kmh)

    var target_pos := car.global_position - car.global_transform.basis.z * 7.5 + Vector3(0, 3.2, 0)
    cam.global_position = cam.global_position.lerp(target_pos, clamp(delta * 7.0, 0.0, 1.0))
    cam.look_at(car.global_position + Vector3(0, 1.1, 0), Vector3.UP)
