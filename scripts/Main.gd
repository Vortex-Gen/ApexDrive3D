extends Node3D

const PbrClass = preload("res://scripts/PbrMaterials.gd")
const WorldClass = preload("res://scripts/WorldBuilder.gd")
const CarClass = preload("res://scripts/CarController.gd")
const BikeClass = preload("res://scripts/BikeController.gd")

var car; var bike; var active_veh; var is_bike: bool = false
var cam: Camera3D; var hud_lbl: Label; var rpm_bar: ProgressBar
var touches: Dictionary = {}; var btn_rects: Dictionary = {}; var btn_panels: Dictionary = {}
var mode_btn: Button; var cam_btn: Button; var veh_btn: Button; var orb_btn: Button; var lgt_btn: Button
var pbr; var sb_normal: StyleBoxFlat; var sb_pressed: StyleBoxFlat
var grade_mat: ShaderMaterial; var god_rays: Array[MeshInstance3D] = []; var sun_dir := Vector3(0.45, 0.62, 0.64)
var orbit_tid: int = -1; var orbit_yaw: float = 0.0; var orbit_pitch: float = 0.24
var orbit_idle_t: float = 0.0; var orbit_locked: bool = false; var shake_t: float = 0.0; var _prev_vy: float = 0.0

func _ready() -> void:
    pbr = PbrClass.new()
    _setup_sky()
    var w = WorldClass.new(); w.pbr = pbr; add_child(w)
    car = CarClass.new(); car.pbr_ref = pbr; car.position = Vector3(0, 1.1, -40); add_child(car)
    bike = BikeClass.new(); bike.pbr_ref = pbr; bike.position = Vector3(5, 1.1, -40)
    bike.freeze = true; bike.visible = false; add_child(bike)
    active_veh = car
    cam = Camera3D.new(); cam.position = Vector3(0, 4.0, -48.0); cam.near = 0.08; cam.far = 900.0
    cam.fov = 60.0; cam.current = true; add_child(cam)
    _setup_god_rays()
    _setup_hud()

func _setup_sky() -> void:
    var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 36, 0)
    sun_dir = -sun.global_transform.basis.z.normalized()
    sun.light_color = Color(1.0, 0.95, 0.87); sun.light_energy = 1.28
    sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    sun.directional_shadow_max_distance = 110.0; sun.directional_shadow_blend_splits = true
    sun.shadow_bias = 0.045; sun.shadow_normal_bias = 1.5; add_child(sun)

    var sky_mat := ShaderMaterial.new(); sky_mat.shader = preload("res://shaders/sky_clouds.gdshader")
    var sky := Sky.new(); sky.sky_material = sky_mat
    var env := Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = 0.84
    env.ambient_light_energy = 1.15; env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 0.97; env.tonemap_white = 6.0; env.glow_enabled = true
    env.glow_intensity = 0.28; env.glow_bloom = 0.08; env.glow_hdr_threshold = 1.15
    env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
    env.fog_light_color = Color(0.68, 0.80, 0.90); env.fog_density = 0.0014; env.fog_sky_affect = 0.28
    var we := WorldEnvironment.new(); we.environment = env; add_child(we)

func _setup_god_rays() -> void:
    var rim := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
    for y in 64:
        var fade_y: float = sin(PI * float(y) / 63.0)
        for x in 64:
            var fade_x: float = pow(sin(PI * float(x) / 63.0), 2.0)
            rim.set_pixel(x, y, Color(1.0, 0.94, 0.78, fade_x * fade_y * 0.11))
    var rmat := StandardMaterial3D.new(); rmat.albedo_texture = ImageTexture.create_from_image(rim)
    rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
    rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rmat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
    rmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
    for rp in [Vector3(-18, 12, -10), Vector3(20, 14, 55), Vector3(-22, 12, 120), Vector3(22, 14, -90)]:
        var ray := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(9.0, 32.0)
        ray.mesh = qm; ray.material_override = rmat; ray.position = rp; ray.rotation_degrees = Vector3(0, 0, -24)
        add_child(ray); god_rays.append(ray)
func _make_style(bg: Color, border: Color, bw: int = 2, rad: int = 12) -> StyleBoxFlat:
    var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = border
    s.set_border_width_all(bw); s.set_corner_radius_all(rad); return s

func _make_tap_btn(parent: Node, txt: String, pos: Vector2, sz: Vector2, cb: Callable) -> Button:
    var b := Button.new(); b.text = txt; b.position = pos; b.size = sz; b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", 15); b.add_theme_color_override("font_color", Color(0.92, 0.95, 0.98))
    b.add_theme_stylebox_override("normal", sb_normal); b.add_theme_stylebox_override("hover", sb_normal)
    b.add_theme_stylebox_override("pressed", sb_pressed); b.pressed.connect(cb); parent.add_child(b); return b

func _switch_vehicle() -> void:
    var old_p: Vector3 = active_veh.global_position + Vector3(0, 0.6, 0)
    var old_r := Vector3(0, active_veh.rotation.y, 0)
    active_veh.freeze = true; active_veh.visible = false; active_veh.linear_velocity = Vector3.ZERO; active_veh.angular_velocity = Vector3.ZERO
    is_bike = not is_bike; active_veh = bike if is_bike else car
    active_veh.position = old_p; active_veh.rotation = old_r; active_veh.freeze = false; active_veh.visible = true
    veh_btn.text = "VEH: BIKE" if is_bike else "VEH: CAR"

func _setup_hud() -> void:
    var post_cl := CanvasLayer.new(); post_cl.layer = 1; add_child(post_cl)
    var post_r := ColorRect.new(); post_r.set_anchors_preset(Control.PRESET_FULL_RECT); post_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
    grade_mat = ShaderMaterial.new(); grade_mat.shader = preload("res://shaders/grade_post.gdshader")
    post_r.material = grade_mat; post_cl.add_child(post_r)

    var cl := CanvasLayer.new(); cl.layer = 2; add_child(cl); var vp: Vector2 = get_viewport().get_visible_rect().size
    sb_normal = _make_style(Color(0.05, 0.07, 0.11, 0.76), Color(0.32, 0.65, 0.90, 0.42), 2, 12)
    sb_pressed = _make_style(Color(0.12, 0.28, 0.44, 0.88), Color(0.45, 0.88, 1.0, 0.85), 2, 12)
    var top_bar := Panel.new(); top_bar.position = Vector2(22, 14); top_bar.size = Vector2(530, 52)
    top_bar.add_theme_stylebox_override("panel", sb_normal); cl.add_child(top_bar)
    hud_lbl = Label.new(); hud_lbl.position = Vector2(16, 6); hud_lbl.add_theme_font_size_override("font_size", 20)
    hud_lbl.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0)); top_bar.add_child(hud_lbl)
    rpm_bar = ProgressBar.new(); rpm_bar.position = Vector2(16, 36); rpm_bar.size = Vector2(498, 8)
    rpm_bar.min_value = 850.0; rpm_bar.max_value = 7200.0; rpm_bar.show_percentage = false
    rpm_bar.add_theme_stylebox_override("background", _make_style(Color(0.1, 0.14, 0.2, 0.8), Color(0, 0, 0, 0), 0, 4))
    rpm_bar.add_theme_stylebox_override("fill", _make_style(Color(0.22, 0.82, 1.0, 0.95), Color(0, 0, 0, 0), 0, 4))
    top_bar.add_child(rpm_bar)

    cam_btn = _make_tap_btn(cl, "CAM: CHASE", Vector2(vp.x - 156, 16), Vector2(136, 44), func():
        active_veh.cam_mode = (active_veh.cam_mode + 1) % 3
        cam_btn.text = ["CAM: CHASE", "CAM: HOOD", "CAM: COCKPIT"][active_veh.cam_mode]
    )
    mode_btn = _make_tap_btn(cl, "GEAR: AUTO", Vector2(vp.x - 300, 16), Vector2(136, 44), func():
        active_veh.auto_gear = not active_veh.auto_gear; mode_btn.text = "GEAR: AUTO" if active_veh.auto_gear else "GEAR: MANUAL"
    )
    veh_btn = _make_tap_btn(cl, "VEH: CAR", Vector2(vp.x - 418, 16), Vector2(110, 44), func(): _switch_vehicle())
    lgt_btn = _make_tap_btn(cl, "LGT: OFF", Vector2(vp.x - 524, 16), Vector2(98, 44), func():
        active_veh.toggle_lights()
        lgt_btn.text = "LGT: %s" % ["OFF", "LOW", "HIGH"][active_veh.get("light_mode") if not is_bike else (1 if active_veh.lights_on else 0)]
    )
    _make_tap_btn(cl, "RESET", Vector2(vp.x - 622, 16), Vector2(90, 44), func():
        active_veh.linear_velocity = Vector3.ZERO; active_veh.angular_velocity = Vector3.ZERO
        active_veh.rotation = Vector3.ZERO; active_veh.position = Vector3(0, 1.2, -40); orbit_yaw = 0.0
    )
    orb_btn = _make_tap_btn(cl, "ORB: AUTO", Vector2(vp.x - 278, 70), Vector2(112, 44), func():
        orbit_locked = not orbit_locked; orb_btn.text = "ORB: LOCK" if orbit_locked else "ORB: AUTO"
    )
    _make_tap_btn(cl, "< IND", Vector2(24, 72), Vector2(86, 40), func():
        active_veh.ind_left = not active_veh.ind_left; if active_veh.ind_left: active_veh.ind_right = false
    )
    _make_tap_btn(cl, "IND >", Vector2(118, 72), Vector2(86, 40), func():
        active_veh.ind_right = not active_veh.ind_right; if active_veh.ind_right: active_veh.ind_left = false
    )
    _make_tap_btn(cl, "G+", Vector2(vp.x - 156, 70), Vector2(64, 44), func(): active_veh.shift_up())
    _make_tap_btn(cl, "G-", Vector2(vp.x - 84, 70), Vector2(64, 44), func(): active_veh.shift_down())

    btn_rects = {
        "left": Rect2(36, vp.y - 154, 118, 118), "right": Rect2(170, vp.y - 154, 118, 118),
        "horn": Rect2(24, 120, 86, 42), "hb": Rect2(vp.x - 442, vp.y - 138, 100, 100),
        "brake": Rect2(vp.x - 324, vp.y - 154, 124, 118), "gas": Rect2(vp.x - 180, vp.y - 188, 140, 152),
    }
    for k in btn_rects.keys():
        var r: Rect2 = btn_rects[k]; var p := Panel.new(); p.position = r.position; p.size = r.size
        p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_theme_stylebox_override("panel", sb_normal)
        var lb := Label.new(); lb.text = {"left": "<", "right": ">", "horn": "HORN", "hb": "HB", "brake": "BRK", "gas": "GAS"}[k]
        lb.size = r.size; lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        lb.add_theme_font_size_override("font_size", 18 if k == "horn" else 24); p.add_child(lb); cl.add_child(p); btn_panels[k] = p

func _is_ui_zone(pos: Vector2) -> bool:
    if pos.y < 126.0: return true
    for k in btn_rects.keys():
        var r: Rect2 = btn_rects[k]
        if r.grow(10.0).has_point(pos): return true
    return false

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if _is_ui_zone(event.position): touches[event.index] = event.position
            elif orbit_tid == -1 and active_veh.cam_mode == 0: orbit_tid = event.index; orbit_idle_t = 0.0
        else:
            touches.erase(event.index)
            if event.index == orbit_tid: orbit_tid = -1; orbit_idle_t = 0.0
    elif event is InputEventScreenDrag:
        if event.index == orbit_tid:
            orbit_yaw -= event.relative.x * 0.007; orbit_pitch = clampf(orbit_pitch + event.relative.y * 0.005, 0.06, 0.85); orbit_idle_t = 0.0
        elif touches.has(event.index): touches[event.index] = event.position

func _btn_held(key: String) -> bool:
    var r: Rect2 = btn_rects[key]
    for p: Vector2 in touches.values():
        if r.has_point(p): return true
    return false

func _physics_process(delta: float) -> void:
    var l_h: bool = Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or _btn_held("left")
    var r_h: bool = Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or _btn_held("right")
    var g_h: bool = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or _btn_held("gas")
    var b_h: bool = Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or _btn_held("brake")
    var hb_h: bool = Input.is_key_pressed(KEY_SPACE) or _btn_held("hb")
    var hrn_h: bool = Input.is_key_pressed(KEY_H) or _btn_held("horn")
    if not is_bike:
        car.horn_on = hrn_h
        if absf(car.linear_velocity.y - _prev_vy) > 1.8: car.car_audio.play_bump()
        _prev_vy = car.linear_velocity.y; car.car_audio.set_cockpit_muffle(active_veh.cam_mode == 2)
    for k in btn_panels.keys():
        var act: bool = (k == "left" and l_h) or (k == "right" and r_h) or (k == "gas" and g_h) or (k == "brake" and b_h) or (k == "hb" and hb_h) or (k == "horn" and hrn_h)
        var pnl: Panel = btn_panels[k]; pnl.add_theme_stylebox_override("panel", sb_pressed if act else sb_normal)
    var steer: float = (1.0 if l_h else 0.0) - (1.0 if r_h else 0.0)
    var kmh: float = active_veh.drive_step(delta, steer, 1.0 if g_h else 0.0, 1.0 if b_h else 0.0, hb_h)
    var g_txt: String = "R" if active_veh.gear == -1 else ("N" if active_veh.gear == 0 else str(active_veh.gear))
    mode_btn.text = "GEAR: AUTO" if active_veh.auto_gear else "GEAR: MANUAL"
    hud_lbl.text = "APEXDRIVE 3D  |  %d KM/H  |  G:%s  |  %d RPM" % [int(kmh), g_txt, int(active_veh.rpm)]
    rpm_bar.value = active_veh.rpm
    grade_mat.set_shader_parameter("speed_norm", clampf((kmh - 110.0) / 80.0, 0.0, 1.0))
    var ray_vis: bool = (-cam.global_transform.basis.z).dot(sun_dir) > 0.25
    for r in god_rays: r.visible = ray_vis

    shake_t += delta * 24.0; var micro_y: float = sin(shake_t) * clampf(kmh / 180.0, 0.0, 1.0) * 0.008
    if active_veh.cam_mode == 2:
        var up_v: Vector3 = bike.body_root.global_transform.basis.y if is_bike else active_veh.global_transform.basis.y
        var off := Vector3(0.0, 1.18 + micro_y, 0.05) if is_bike else Vector3(0.38, 1.12 + micro_y, -0.06)
        var aim := Vector3(0.0, 1.02, 16.0) if is_bike else Vector3(0.30, 0.99, 14.0)
        cam.global_position = active_veh.to_global(off); cam.look_at(active_veh.to_global(aim), up_v); cam.fov = 82.0
    elif active_veh.cam_mode == 1:
        cam.global_position = active_veh.to_global(Vector3(0.0, 1.14 + micro_y, 0.92))
        cam.look_at(active_veh.to_global(Vector3(0.0, 1.01, 22.0)), Vector3.UP)
        cam.fov = lerpf(74.0, 84.0, clampf(kmh / 140.0, 0.0, 1.0))
    else:
        if orbit_tid == -1 and kmh > 6.0 and not orbit_locked:
            orbit_idle_t += delta
            if orbit_idle_t > 2.5:
                orbit_yaw = lerpf(orbit_yaw, 0.0, clampf(delta * 2.5, 0.0, 1.0))
                orbit_pitch = lerpf(orbit_pitch, 0.24, clampf(delta * 2.5, 0.0, 1.0))
        var dist: float = 4.6 if is_bike else 7.2
        var pivot: Vector3 = active_veh.global_position + Vector3(0, 1.35, 0)
        var local_off := Vector3(sin(orbit_yaw) * cos(orbit_pitch), sin(orbit_pitch), -cos(orbit_yaw) * cos(orbit_pitch)) * dist
        var desired: Vector3 = pivot + (active_veh.global_transform.basis * local_off)
        desired.y = maxf(desired.y, active_veh.global_position.y + 0.55)
        var excl: Array[RID] = [active_veh.get_rid()]
        var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pivot, desired, 0xFFFFFFFF, excl))
        if not hit.is_empty(): desired = hit["position"] + (pivot - desired).normalized() * 0.45
        cam.global_position = cam.global_position.lerp(desired, clampf(delta * 10.0, 0.0, 1.0))
        cam.look_at(active_veh.global_position + Vector3(0, 1.05, 0), Vector3.UP)
        cam.fov = lerpf(58.0, 72.0, clampf(kmh / 160.0, 0.0, 1.0))
