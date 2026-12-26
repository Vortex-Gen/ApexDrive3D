extends Node3D

const WorldClass = preload("res://scripts/WorldBuilder.gd")
const CarClass = preload("res://scripts/CarController.gd")

var car
var cam: Camera3D
var hud_lbl: Label
var touches := {}
var btn_rects := {}
var mode_btn: Button
var cam_btn: Button

func _ready() -> void:
    _setup_sky()
    add_child(WorldClass.new())
    car = CarClass.new()
    car.position = Vector3(0, 1.1, -40)
    add_child(car)

    cam = Camera3D.new()
    cam.position = Vector3(0, 4.2, -48.0)
    cam.fov = 72.0
    cam.current = true
    add_child(cam)
    _setup_hud()

func _setup_sky() -> void:
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-45, 38, 0)
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 110.0
    add_child(sun)

    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.10, 0.34, 0.72)
    sky_mat.sky_horizon_color = Color(0.66, 0.82, 0.96)
    var sky := Sky.new()
    sky.sky_material = sky_mat
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    var we := WorldEnvironment.new()
    we.environment = env
    add_child(we)

func _make_tap_btn(parent: Node, txt: String, pos: Vector2, sz: Vector2, cb: Callable) -> Button:
    var b := Button.new()
    b.text = txt
    b.position = pos
    b.size = sz
    b.focus_mode = Control.FOCUS_NONE
    b.pressed.connect(cb)
    parent.add_child(b)
    return b

func _setup_hud() -> void:
    var cl := CanvasLayer.new()
    add_child(cl)
    var vp := get_viewport().get_visible_rect().size

    hud_lbl = Label.new()
    hud_lbl.position = Vector2(28, 18)
    hud_lbl.add_theme_font_size_override("font_size", 26)
    cl.add_child(hud_lbl)

    # Top-right & mid utility buttons (single tap)
    cam_btn = _make_tap_btn(cl, "CAM: CHASE", Vector2(vp.x - 160, 18), Vector2(138, 44), func():
        car.cam_mode = (car.cam_mode + 1) % 3
        cam_btn.text = ["CAM: CHASE", "CAM: HOOD", "CAM: COCKPIT"][car.cam_mode]
    )
    mode_btn = _make_tap_btn(cl, "GEAR: AUTO", Vector2(vp.x - 310, 18), Vector2(138, 44), func():
        car.auto_gear = not car.auto_gear
        mode_btn.text = "GEAR: AUTO" if car.auto_gear else "GEAR: MANUAL"
    )
    _make_tap_btn(cl, "LIGHTS", Vector2(vp.x - 436, 18), Vector2(114, 44), func(): car.toggle_lights())
    _make_tap_btn(cl, "RESET", Vector2(vp.x - 546, 18), Vector2(98, 44), func():
        car.linear_velocity = Vector3.ZERO
        car.angular_velocity = Vector3.ZERO
        car.rotation = Vector3.ZERO
        car.position = Vector3(0, 1.2, -40)
    )
    _make_tap_btn(cl, "< IND", Vector2(28, 66), Vector2(88, 42), func():
        car.ind_left = not car.ind_left
        if car.ind_left: car.ind_right = false
    )
    _make_tap_btn(cl, "IND >", Vector2(126, 66), Vector2(88, 42), func():
        car.ind_right = not car.ind_right
        if car.ind_right: car.ind_left = false
    )
    _make_tap_btn(cl, "G+", Vector2(vp.x - 160, 74), Vector2(64, 46), func(): car.shift_up())
    _make_tap_btn(cl, "G-", Vector2(vp.x - 86, 74), Vector2(64, 46), func(): car.shift_down())

    # Multi-Touch Driving Pedals
    btn_rects = {
        "left": Rect2(38, vp.y - 155, 118, 118),
        "right": Rect2(174, vp.y - 155, 118, 118),
        "hb": Rect2(vp.x - 445, vp.y - 140, 100, 100),
        "brake": Rect2(vp.x - 325, vp.y - 155, 125, 118),
        "gas": Rect2(vp.x - 180, vp.y - 190, 140, 155),
    }
    var labels := {"left": "<", "right": ">", "hb": "HB", "brake": "BRK", "gas": "GAS"}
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
    var hb := Input.is_key_pressed(KEY_SPACE) or _btn_held("hb")

    var kmh: float = car.drive_step(delta, steer, gas, brk, hb)
    var g_txt := "R" if car.gear == -1 else ("N" if car.gear == 0 else str(car.gear))
    mode_btn.text = "GEAR: AUTO" if car.auto_gear else "GEAR: MANUAL"
    hud_lbl.text = "APEXDRIVE 3D  |  %d KM/H  |  G:%s  |  %d RPM" % [int(kmh), g_txt, int(car.rpm)]

    if car.cam_mode == 2:
        cam.global_position = car.to_global(Vector3(0.36, 1.02, 0.08))
        cam.look_at(car.to_global(Vector3(0.36, 0.96, 12.0)), car.global_transform.basis.y)
        cam.fov = 76.0
    elif car.cam_mode == 1:
        cam.global_position = car.to_global(Vector3(0.0, 1.18, 0.95))
        cam.look_at(car.to_global(Vector3(0.0, 0.95, 16.0)), Vector3.UP)
        cam.fov = lerpf(74.0, 86.0, clampf(kmh / 140.0, 0.0, 1.0))
    else:
        var target_pos: Vector3 = car.global_position - car.global_transform.basis.z * 7.2 + Vector3(0, 2.8, 0)
        cam.global_position = cam.global_position.lerp(target_pos, clampf(delta * 8.5, 0.0, 1.0))
        cam.look_at(car.global_position + Vector3(0, 1.05, 0), Vector3.UP)
        cam.fov = lerpf(70.0, 84.0, clampf(kmh / 140.0, 0.0, 1.0))
