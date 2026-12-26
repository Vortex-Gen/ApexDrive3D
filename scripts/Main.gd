extends Node3D

const PbrClass = preload("res://scripts/PbrMaterials.gd")
const WorldClass = preload("res://scripts/WorldStreamer.gd")
const CarClass = preload("res://scripts/CarController.gd")
const BikeClass = preload("res://scripts/BikeController.gd")
const EnvMgrClass = preload("res://scripts/EnvironmentManager.gd")
const SigMgrClass = preload("res://scripts/TrafficSignalManager.gd")
const HumSysClass = preload("res://scripts/HumanoidSystem.gd")
const TrafficClass = preload("res://scripts/TrafficAI.gd")
const SkidClass = preload("res://scripts/SkidMarkPool.gd")
const LocClass = preload("res://scripts/LocaleManager.gd")
const JudgeClass = preload("res://scripts/RuleJudge.gd")
const AcadClass = preload("res://scripts/AcademyManager.gd")
const RadarClass = preload("res://scripts/RadarHud.gd")
const AcadUIClass = preload("res://scripts/AcademyUI.gd")
const NetClass = preload("res://scripts/NetClient.gd")
const UpdClass = preload("res://scripts/ConfigUpdater.gd")
const BillClass = preload("res://scripts/BillboardManager.gd")
const MonetClass = preload("res://scripts/MonetizationManager.gd")
const ProfClass = preload("res://scripts/ProfilerHud.gd")
const CAR_IDS := ["SEDAN", "HATCH", "SUV", "SUPER"]; const BIKE_IDS := ["SBK", "NAKED", "CAFE", "125CC"]

var world_stream; var car; var bike; var active_veh; var is_bike: bool = false
var env_mgr; var sig_mgr; var hum_sys; var traffic_ai; var skid_pool; var loc; var judge; var acad; var radar; var acad_ui
var net_cli; var upd; var bill_mgr; var monet; var prof_hud; var last_lesson_idx: int = 0
var car_idx: int = 0; var bike_idx: int = 0; var steer_mode: int = 0
var cam: Camera3D; var sun: DirectionalLight3D; var world_env: WorldEnvironment
var hud_lbl: Label; var toast_lbl: Label; var toast_t: float = 0.0; var rpm_bar: ProgressBar
var touches: Dictionary = {}; var btn_rects: Dictionary = {}; var btn_panels: Dictionary = {}
var mode_btn: Button; var cam_btn: Button; var veh_btn: Button; var mdl_btn: Button; var str_btn: Button
var orb_btn: Button; var lgt_btn: Button; var env_btn: Button; var qual_btn: Button; var net_btn: Button; var pbr
var sb_normal: StyleBoxFlat; var sb_pressed: StyleBoxFlat
var orbit_tid: int = -1; var whl_tid: int = -1; var whl_steer: float = 0.0
var orbit_yaw: float = 0.0; var orbit_pitch: float = 0.24; var orbit_idle_t: float = 0.0
var orbit_locked: bool = false; var shake_t: float = 0.0; var _prev_vy: float = 0.0; var qual_idx: int = 1

func _ready() -> void:
	pbr = PbrClass.new(); _setup_sky()
	world_stream = WorldClass.new(); world_stream.pbr = pbr; add_child(world_stream)
	car = CarClass.new(); car.pbr_ref = pbr; car.position = Vector3(-4.8, 1.1, -48); add_child(car)
	bike = BikeClass.new(); bike.pbr_ref = pbr; bike.position = Vector3(5, 1.1, -48); bike.freeze = true; bike.visible = false; add_child(bike)
	active_veh = car
	cam = Camera3D.new(); cam.position = Vector3(-4.8, 4.0, -56.0); cam.near = 0.08; cam.far = 900.0; cam.fov = 60.0; cam.current = true; add_child(cam)
	env_mgr = EnvMgrClass.new(); add_child(env_mgr); env_mgr.setup(sun, world_env, pbr, cam)
	sig_mgr = SigMgrClass.new(); add_child(sig_mgr)
	hum_sys = HumSysClass.new(); hum_sys.signal_mgr = sig_mgr; hum_sys.env_mgr = env_mgr; add_child(hum_sys)
	traffic_ai = TrafficClass.new(); traffic_ai.signal_mgr = sig_mgr; traffic_ai.env_mgr = env_mgr; traffic_ai.pbr = pbr; add_child(traffic_ai)
	skid_pool = SkidClass.new(); add_child(skid_pool); loc = LocClass.new(); add_child(loc); judge = JudgeClass.new(); acad = AcadClass.new(); add_child(acad)
	net_cli = NetClass.new(); add_child(net_cli); upd = UpdClass.new(); add_child(upd)
	bill_mgr = BillClass.new(); add_child(bill_mgr); bill_mgr.setup(world_stream.bm.billboard_mat)
	monet = MonetClass.new(); add_child(monet)
	upd.update_found.connect(func(v, _n, _u): _show_toast("UPDATE v%s AVAILABLE ON GITHUB!" % v))
	sig_mgr.red_light_jumped.connect(func(): judge.record_violation("red_light", 25))
	judge.infraction.connect(func(cid, _pts): _show_toast(loc.tr_key(cid)); loc.play_cue(cid))
	acad.lesson_finished.connect(func(ok, sc, tk, rw): loc.coins += rw; loc.xp += rw; loc.save_all(); acad_ui.show_result(ok, sc, tk, rw, judge.log_items))
	_setup_hud(); _apply_quality(1)

func _setup_sky() -> void:
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 36, 0); sun.light_color = Color(1.0, 0.96, 0.88); sun.light_energy = 1.28
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 85.0; sun.directional_shadow_blend_splits = true; sun.shadow_bias = 0.018; sun.shadow_normal_bias = 0.45; add_child(sun)
	var sky_mat := ShaderMaterial.new(); sky_mat.shader = preload("res://shaders/sky_clouds.gdshader")
	var sky := Sky.new(); sky.sky_material = sky_mat; var env := Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = 0.84; env.ambient_light_energy = 1.12
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 0.97; env.tonemap_white = 6.0; env.glow_enabled = true
	env.glow_intensity = 0.28; env.glow_bloom = 0.08; env.glow_hdr_threshold = 1.15; env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.68, 0.80, 0.90); env.fog_density = 0.0012; env.fog_sky_affect = 0.28
	world_env = WorldEnvironment.new(); world_env.environment = env; add_child(world_env)
func _apply_quality(idx: int) -> void:
	qual_idx = idx; sun.directional_shadow_max_distance = [55.0, 85.0, 120.0][idx]
	get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][idx]
	if qual_btn: qual_btn.text = "QUAL: %s" % ["LOW", "MED", "HIGH"][idx]
func _show_toast(msg: String) -> void: toast_lbl.text = msg; toast_lbl.visible = true; toast_t = 2.6
func _make_style(bg: Color, border: Color, bw: int = 2, rad: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = border; s.set_border_width_all(bw); s.set_corner_radius_all(rad); return s
func _make_tap_btn(parent: Node, txt: String, pos: Vector2, sz: Vector2, cb: Callable) -> Button:
	var b := Button.new(); b.text = txt; b.position = pos; b.size = sz; b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13); b.add_theme_color_override("font_color", Color(0.92, 0.95, 0.98))
	b.add_theme_stylebox_override("normal", sb_normal); b.add_theme_stylebox_override("hover", sb_normal)
	b.add_theme_stylebox_override("pressed", sb_pressed); b.pressed.connect(cb); parent.add_child(b); return b
func _switch_vehicle(force_bike: int = -1) -> void:
	var want: bool = (not is_bike) if force_bike == -1 else (force_bike == 1)
	if want == is_bike: return
	var old_p: Vector3 = active_veh.global_position + Vector3(0, 0.6, 0); var old_r := Vector3(0, active_veh.rotation.y, 0)
	active_veh.set_horn(false); active_veh.freeze = true; active_veh.visible = false; active_veh.linear_velocity = Vector3.ZERO; active_veh.angular_velocity = Vector3.ZERO
	is_bike = want; active_veh = bike if is_bike else car; active_veh.position = old_p; active_veh.rotation = old_r; active_veh.freeze = false; active_veh.visible = true
	veh_btn.text = "VEH: BIKE" if is_bike else "VEH: CAR"; rpm_bar.max_value = active_veh.max_rpm; mdl_btn.text = BIKE_IDS[bike_idx] if is_bike else CAR_IDS[car_idx]
func _cycle_model() -> void:
	if is_bike: bike_idx = (bike_idx + 1) % BIKE_IDS.size(); bike.apply_spec(BIKE_IDS[bike_idx]); mdl_btn.text = BIKE_IDS[bike_idx]
	else: car_idx = (car_idx + 1) % CAR_IDS.size(); car.apply_spec(CAR_IDS[car_idx]); mdl_btn.text = CAR_IDS[car_idx]
	rpm_bar.max_value = active_veh.max_rpm
func _start_lesson(idx: int) -> void:
	last_lesson_idx = idx; var l: Dictionary = acad.start_lesson(idx); _switch_vehicle(1 if l["veh"] == "BIKE" else 0)
	active_veh.linear_velocity = Vector3.ZERO; active_veh.angular_velocity = Vector3.ZERO; active_veh.position = l["spawn"]; active_veh.rotation = Vector3(0, l["rot"], 0)
	env_mgr.apply_preset(l["env"]); env_btn.text = env_mgr.NAMES[l["env"]]; judge.reset(); _show_toast(loc.tr_key(l["key"]))

func _setup_hud() -> void:
	var cl := CanvasLayer.new(); cl.layer = 2; add_child(cl); var vp: Vector2 = get_viewport().get_visible_rect().size
	radar = RadarClass.new(); radar.set_anchors_preset(Control.PRESET_FULL_RECT); radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar.wheel_rect = Rect2(36, vp.y - 196, 175, 175); cl.add_child(radar)
	prof_hud = ProfClass.new(); prof_hud.world_ref = world_stream; cl.add_child(prof_hud)
	sb_normal = _make_style(Color(0.05, 0.07, 0.11, 0.76), Color(0.32, 0.65, 0.90, 0.42), 2, 12)
	sb_pressed = _make_style(Color(0.12, 0.28, 0.44, 0.88), Color(0.45, 0.88, 1.0, 0.85), 2, 12)
	var top_bar := Panel.new(); top_bar.position = Vector2(22, 14); top_bar.size = Vector2(540, 52); top_bar.add_theme_stylebox_override("panel", sb_normal); cl.add_child(top_bar)
	hud_lbl = Label.new(); hud_lbl.position = Vector2(14, 6); hud_lbl.add_theme_font_size_override("font_size", 18); hud_lbl.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0)); top_bar.add_child(hud_lbl)
	rpm_bar = ProgressBar.new(); rpm_bar.position = Vector2(14, 36); rpm_bar.size = Vector2(512, 8); rpm_bar.min_value = 850.0; rpm_bar.max_value = active_veh.max_rpm; rpm_bar.show_percentage = false
	rpm_bar.add_theme_stylebox_override("background", _make_style(Color(0.1, 0.14, 0.2, 0.8), Color(0, 0, 0, 0), 0, 4))
	rpm_bar.add_theme_stylebox_override("fill", _make_style(Color(0.22, 0.82, 1.0, 0.95), Color(0, 0, 0, 0), 0, 4)); top_bar.add_child(rpm_bar)
	toast_lbl = Label.new(); toast_lbl.position = Vector2(vp.x * 0.5 - 260, 122); toast_lbl.size = Vector2(520, 36)
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; toast_lbl.add_theme_font_size_override("font_size", 20); toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.25)); toast_lbl.visible = false; cl.add_child(toast_lbl)

	cam_btn = _make_tap_btn(cl, "CAM: CHASE", Vector2(vp.x - 138, 16), Vector2(118, 42), func(): active_veh.cam_mode = (active_veh.cam_mode + 1) % 3; cam_btn.text = ["CAM: CHASE", "CAM: HOOD", "CAM: COCKPIT"][active_veh.cam_mode])
	mode_btn = _make_tap_btn(cl, "GEAR: AUTO", Vector2(vp.x - 264, 16), Vector2(118, 42), func(): active_veh.auto_gear = not active_veh.auto_gear; mode_btn.text = "GEAR: AUTO" if active_veh.auto_gear else "GEAR: MANUAL")
	veh_btn = _make_tap_btn(cl, "VEH: CAR", Vector2(vp.x - 368, 16), Vector2(96, 42), func(): _switch_vehicle())
	lgt_btn = _make_tap_btn(cl, "LGT: OFF", Vector2(vp.x - 462, 16), Vector2(86, 42), func(): active_veh.toggle_lights(); lgt_btn.text = "LGT: %s" % ["OFF", "LOW", "HIGH"][active_veh.light_mode])
	_make_tap_btn(cl, "ACADEMY", Vector2(vp.x - 564, 16), Vector2(94, 42), func(): acad_ui.refresh_labels(); acad_ui.lessons_panel.visible = true)
	_make_tap_btn(cl, "LANG", Vector2(vp.x - 636, 16), Vector2(64, 42), func(): acad_ui.lang_panel.visible = true)
	net_btn = _make_tap_btn(cl, "NET: OFF", Vector2(vp.x - 758, 66), Vector2(88, 40), func(): net_btn.text = net_cli.toggle_online())
	env_btn = _make_tap_btn(cl, "DAY CLEAR", Vector2(vp.x - 664, 66), Vector2(110, 40), func(): env_btn.text = env_mgr.cycle_preset())
	mdl_btn = _make_tap_btn(cl, "SEDAN", Vector2(vp.x - 546, 66), Vector2(86, 40), func(): _cycle_model())
	qual_btn = _make_tap_btn(cl, "QUAL: MED", Vector2(vp.x - 452, 66), Vector2(96, 40), func(): _apply_quality((qual_idx + 1) % 3))
	str_btn = _make_tap_btn(cl, "STR: BTN", Vector2(vp.x - 348, 66), Vector2(88, 40), func():
		steer_mode = (steer_mode + 1) % 3; str_btn.text = ["STR: BTN", "STR: WHL", "STR: TILT"][steer_mode]
		radar.wheel_mode = (steer_mode == 1); btn_panels["left"].visible = (steer_mode == 0); btn_panels["right"].visible = (steer_mode == 0)
	)
	orb_btn = _make_tap_btn(cl, "ORB: AUTO", Vector2(vp.x - 252, 66), Vector2(92, 40), func(): orbit_locked = not orbit_locked; orb_btn.text = "ORB: LOCK" if orbit_locked else "ORB: AUTO")
	_make_tap_btn(cl, "G+", Vector2(vp.x - 152, 66), Vector2(60, 40), func(): active_veh.shift_up())
	_make_tap_btn(cl, "G-", Vector2(vp.x - 84, 66), Vector2(60, 40), func(): active_veh.shift_down())
	_make_tap_btn(cl, "< IND", Vector2(24, 72), Vector2(78, 38), func(): active_veh.ind_left = not active_veh.ind_left; if active_veh.ind_left: active_veh.ind_right = false)
	_make_tap_btn(cl, "IND >", Vector2(108, 72), Vector2(78, 38), func(): active_veh.ind_right = not active_veh.ind_right; if active_veh.ind_right: active_veh.ind_left = false)
	_make_tap_btn(cl, "WIPER", Vector2(194, 72), Vector2(72, 38), func(): active_veh.toggle_wipers())
	_make_tap_btn(cl, "HAZ", Vector2(274, 72), Vector2(62, 38), func(): active_veh.toggle_hazard())
	_make_tap_btn(cl, "QA", Vector2(344, 72), Vector2(56, 38), func(): prof_hud.visible = not prof_hud.visible)
	_make_tap_btn(cl, "RST", Vector2(408, 72), Vector2(58, 38), func(): active_veh.linear_velocity = Vector3.ZERO; active_veh.angular_velocity = Vector3.ZERO; active_veh.rotation = Vector3.ZERO; active_veh.position = Vector3(-4.8, 1.2, -48); orbit_yaw = 0.0)

	btn_rects = {"left": Rect2(36, vp.y - 154, 118, 118), "right": Rect2(170, vp.y - 154, 118, 118), "horn": Rect2(180, 120, 80, 40), "hb": Rect2(vp.x - 442, vp.y - 138, 100, 100), "brake": Rect2(vp.x - 324, vp.y - 154, 124, 118), "gas": Rect2(vp.x - 180, vp.y - 188, 140, 152)}
	for k in btn_rects.keys():
		var r: Rect2 = btn_rects[k]; var p := Panel.new(); p.position = r.position; p.size = r.size; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_theme_stylebox_override("panel", sb_normal)
		var lb := Label.new(); lb.text = {"left": "<", "right": ">", "horn": "HORN", "hb": "HB", "brake": "BRK", "gas": "GAS"}[k]
		lb.size = r.size; lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; lb.add_theme_font_size_override("font_size", 16 if k == "horn" else 24); p.add_child(lb); cl.add_child(p); btn_panels[k] = p
	acad_ui = AcadUIClass.new(); add_child(acad_ui); acad_ui.setup(loc)
	acad_ui.language_picked.connect(func(c): loc.set_language(c); acad_ui.refresh_labels())
	acad_ui.lesson_picked.connect(func(idx): _start_lesson(idx))
	acad_ui.free_roam_picked.connect(func(): acad.stop_lesson(); judge.reset())
	acad_ui.reward_retry_req.connect(func(): monet.request_rewarded("EXAM_RETRY", func(): _start_lesson(last_lesson_idx)))
	acad_ui.reward_double_req.connect(func(c): monet.request_rewarded("DOUBLE_COINS", func(): loc.coins += c; loc.save_all(); _show_toast("+%d BONUS COINS!" % c)))
func _is_ui_zone(pos: Vector2) -> bool:
	if pos.y < 118.0: return true
	if steer_mode == 1 and radar.wheel_rect.grow(14.0).has_point(pos): return true
	for k in btn_rects.keys():
		if (k in ["left", "right"]) and steer_mode != 0: continue
		if (btn_rects[k] as Rect2).grow(10.0).has_point(pos): return true
	return false
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if steer_mode == 1 and radar.wheel_rect.grow(16.0).has_point(event.position): whl_tid = event.index; _upd_wheel(event.position)
			elif _is_ui_zone(event.position): touches[event.index] = event.position
			elif orbit_tid == -1 and active_veh.cam_mode == 0: orbit_tid = event.index; orbit_idle_t = 0.0
		else:
			touches.erase(event.index)
			if event.index == whl_tid: whl_tid = -1; whl_steer = 0.0
			if event.index == orbit_tid: orbit_tid = -1; orbit_idle_t = 0.0
	elif event is InputEventScreenDrag:
		if event.index == whl_tid: _upd_wheel(event.position)
		elif event.index == orbit_tid: orbit_yaw -= event.relative.x * 0.007; orbit_pitch = clampf(orbit_pitch + event.relative.y * 0.005, 0.06, 0.85); orbit_idle_t = 0.0
		elif touches.has(event.index): touches[event.index] = event.position
func _upd_wheel(pos: Vector2) -> void: whl_steer = clampf(-(pos - radar.wheel_rect.get_center()).x / 72.0, -1.0, 1.0)
func _btn_held(key: String) -> bool:
	var r: Rect2 = btn_rects[key]; for p: Vector2 in touches.values(): if r.has_point(p): return true
	return false

func _physics_process(delta: float) -> void:
	var l_h: bool = Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or (steer_mode == 0 and _btn_held("left"))
	var r_h: bool = Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or (steer_mode == 0 and _btn_held("right"))
	var g_h: bool = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or _btn_held("gas")
	var b_h: bool = Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or _btn_held("brake")
	var hb_h: bool = Input.is_key_pressed(KEY_SPACE) or _btn_held("hb"); var hrn_h: bool = Input.is_key_pressed(KEY_H) or _btn_held("horn")
	active_veh.set_horn(hrn_h); car.night_dim = (env_mgr.current_preset == 2)
	if absf(active_veh.linear_velocity.y - _prev_vy) > 1.8 and active_veh.car_audio: active_veh.car_audio.play_bump()
	_prev_vy = active_veh.linear_velocity.y
	if active_veh.car_audio: active_veh.car_audio.set_cockpit_muffle(active_veh.cam_mode == 2)
	for k in btn_panels.keys():
		var act: bool = (k == "left" and l_h) or (k == "right" and r_h) or (k == "gas" and g_h) or (k == "brake" and b_h) or (k == "hb" and hb_h) or (k == "horn" and hrn_h)
		(btn_panels[k] as Panel).add_theme_stylebox_override("panel", sb_pressed if act else sb_normal)
	var steer: float = (1.0 if l_h else 0.0) - (1.0 if r_h else 0.0)
	if steer_mode == 1 and whl_tid != -1: steer = whl_steer
	elif steer_mode == 2: steer = clampf(-Input.get_accelerometer().x * 0.22, -1.0, 1.0)
	radar.wheel_angle = lerpf(radar.wheel_angle, -steer * 1.4, clampf(delta * 10.0, 0.0, 1.0))
	var kmh: float = active_veh.drive_step(delta, steer, 1.0 if g_h else 0.0, 1.0 if b_h else 0.0, hb_h)
	var g_txt: String = "R" if active_veh.gear == -1 else ("N" if active_veh.gear == 0 else str(active_veh.gear))
	mode_btn.text = "GEAR: AUTO" if active_veh.auto_gear else "GEAR: MANUAL"
	var biome: String = world_stream.get_biome_name(active_veh.global_position)
	hud_lbl.text = "%d KMH | G:%s | SCR:%d | %s" % [int(kmh), g_txt, judge.score, biome]
	rpm_bar.value = active_veh.rpm; env_mgr.step(delta, qual_idx); bill_mgr.step(delta)
	active_veh.surface_grip_mult = world_stream.get_surface_grip(active_veh.global_position, 0.92 if env_mgr.current_preset == 3 else 0.15)
	var ev_msg: String = world_stream.step(delta, active_veh, kmh); if ev_msg != "": _show_toast(ev_msg)
	var amsg: String = acad.step(delta, active_veh, judge.score); if amsg != "": _show_toast(amsg)
	sig_mgr.step(delta, active_veh.global_position, kmh)
	judge.step(delta, active_veh, steer, biome, env_mgr.current_preset, traffic_ai.cars)
	hum_sys.step(delta, active_veh.global_position, kmh, hrn_h, qual_idx)
	traffic_ai.step(delta, active_veh.global_position, active_veh.light_mode, qual_idx)
	var n_txt: String = net_cli.step(delta, active_veh, is_bike)
	if net_cli.active: net_btn.text = n_txt
	if active_veh.fuel < 8.0 and not monet.panel.visible:
		monet.prompt_reward("FUEL_TANK", "LOW FUEL!", "Watch short ad for instant FREE Full Tank?", func(): active_veh.refuel(100.0); _show_toast("FULL TANK REFUELED!"))
	if toast_t > 0.0: toast_t -= delta; if toast_t <= 0.0: toast_lbl.visible = false
	radar.veh_pos = active_veh.global_position; radar.veh_yaw = active_veh.rotation.y
	radar.fuel_pts = world_stream.hooks["fuel_pads"]; radar.sig_green = (sig_mgr.get_phase("NS") == 0)
	radar.has_tgt = not acad.active_lesson.is_empty(); radar.lesson_tgt = acad.get_target(); radar.queue_redraw()
	if active_veh.slip_amount > 0.36 and kmh > 14.0:
		var r_v: Vector3 = active_veh.global_transform.basis.x
		if is_bike: skid_pool.add_skid(0, bike.rear_wheel.get_contact_point() + Vector3(0, 0.025, 0), r_v, active_veh.slip_amount)
		else: skid_pool.add_skid(0, car.rear_wheels[0].get_contact_point() + Vector3(0, 0.025, 0), r_v, active_veh.slip_amount); skid_pool.add_skid(1, car.rear_wheels[1].get_contact_point() + Vector3(0, 0.025, 0), r_v, active_veh.slip_amount)
	else: skid_pool.clear_trail(0); skid_pool.clear_trail(1)
	shake_t += delta * 24.0; var micro_y: float = sin(shake_t) * clampf(kmh / 180.0, 0.0, 1.0) * 0.008
	if active_veh.cam_mode == 2:
		var up_v: Vector3 = bike.body_root.global_transform.basis.y if is_bike else active_veh.global_transform.basis.y
		cam.global_position = active_veh.to_global(Vector3(0.0, 1.24 + micro_y, 0.08) if is_bike else Vector3(0.38, 1.12 + micro_y, -0.06))
		cam.look_at(active_veh.to_global(Vector3(0.0, 1.02, 16.0) if is_bike else Vector3(0.30, 0.99, 14.0)), up_v); cam.fov = 82.0
	elif active_veh.cam_mode == 1:
		cam.global_position = active_veh.to_global(Vector3(0.0, 1.14 + micro_y, 0.92)); cam.look_at(active_veh.to_global(Vector3(0.0, 1.01, 22.0)), Vector3.UP)
		cam.fov = lerpf(74.0, 84.0, clampf(kmh / 140.0, 0.0, 1.0))
	else:
		if orbit_tid == -1 and kmh > 6.0 and not orbit_locked:
			orbit_idle_t += delta; if orbit_idle_t > 2.5: orbit_yaw = lerpf(orbit_yaw, 0.0, clampf(delta * 2.5, 0.0, 1.0)); orbit_pitch = lerpf(orbit_pitch, 0.24, clampf(delta * 2.5, 0.0, 1.0))
		var dist: float = 4.6 if is_bike else 7.2; var pivot: Vector3 = active_veh.global_position + Vector3(0, 1.35, 0)
		var desired: Vector3 = pivot + (active_veh.global_transform.basis * (Vector3(sin(orbit_yaw) * cos(orbit_pitch), sin(orbit_pitch), -cos(orbit_yaw) * cos(orbit_pitch)) * dist))
		desired.y = maxf(desired.y, active_veh.global_position.y + 0.55)
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pivot, desired, 1, [active_veh.get_rid()]))
		if not hit.is_empty(): desired = hit["position"] + (pivot - desired).normalized() * 0.45
		cam.global_position = cam.global_position.lerp(desired, clampf(delta * 10.0, 0.0, 1.0)); cam.look_at(active_veh.global_position + Vector3(0, 1.05, 0), Vector3.UP)
		cam.fov = lerpf(58.0, 72.0, clampf(kmh / 160.0, 0.0, 1.0))
func _on_double_coins(c: int) -> void:
    monet.request_rewarded("DOUBLE_COINS", func():
        loc.coins += c; loc.save_all(); _show_toast("+%d BONUS COINS!" % c)
    )
func _on_cam_tap() -> void:
    active_veh.cam_mode = (active_veh.cam_mode + 1) % 3
    cam_btn.text = ["CHASE", "HOOD", "COCKPIT"][active_veh.cam_mode]
func _on_gear_mode_tap() -> void:
    active_veh.auto_gear = not active_veh.auto_gear
    mode_btn.text = "GEAR: AUTO" if active_veh.auto_gear else "GEAR: MANUAL"
func _on_steer_mode_tap() -> void:
    steer_mode = (steer_mode + 1) % 3
    str_btn.text = ["STR: BTN", "STR: WHL", "STR: TILT"][steer_mode]
    radar.wheel_mode = (steer_mode == 1)
    real_hud.steer_mode = steer_mode
func _on_orb_tap() -> void:
    orbit_locked = not orbit_locked
    orb_btn.text = "ORB: LOCK" if orbit_locked else "ORB: AUTO"
func _on_reset_tap() -> void:
    active_veh.linear_velocity = Vector3.ZERO; active_veh.angular_velocity = Vector3.ZERO
    active_veh.rotation = Vector3.ZERO; active_veh.position = Vector3(-4.8, 1.2, -48); orbit_yaw = 0.0

func _is_ui_zone(pos: Vector2) -> bool:
    if pos.y < 126.0: return true
    if menu_panel.visible and menu_panel.get_rect().has_point(pos): return true
    if steer_mode == 1 and radar.wheel_rect.grow(14.0).has_point(pos): return true
    for r: Rect2 in [real_hud.gas_rect, real_hud.brk_rect, real_hud.hb_rect]:
        if r.grow(10.0).has_point(pos): return true
    if steer_mode == 0 and (real_hud.left_rect.grow(10.0).has_point(pos) or real_hud.right_rect.grow(10.0).has_point(pos)): return true
    return false

func _handle_icon_tap(pos: Vector2) -> bool:
    var ir: Dictionary = real_hud.icon_rects
    if (ir["ind_l"] as Rect2).has_point(pos):
        active_veh.ind_left = not active_veh.ind_left
        if active_veh.ind_left: active_veh.ind_right = false
        return true
    if (ir["ind_r"] as Rect2).has_point(pos):
        active_veh.ind_right = not active_veh.ind_right
        if active_veh.ind_right: active_veh.ind_left = false
        return true
    if (ir["lights"] as Rect2).has_point(pos): active_veh.toggle_lights(); return true
    if (ir["hazard"] as Rect2).has_point(pos): active_veh.toggle_hazard(); return true
    if (ir["wiper"] as Rect2).has_point(pos): active_veh.toggle_wipers(); return true
    return false

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if _handle_icon_tap(event.position): return
            if steer_mode == 1 and radar.wheel_rect.grow(16.0).has_point(event.position):
                whl_tid = event.index; whl_steer = clampf(-(event.position - radar.wheel_rect.get_center()).x / 72.0, -1.0, 1.0)
            elif _is_ui_zone(event.position): touches[event.index] = event.position
            elif orbit_tid == -1 and active_veh.cam_mode == 0: orbit_tid = event.index; orbit_idle_t = 0.0
        else:
            touches.erase(event.index)
            if event.index == whl_tid: whl_tid = -1; whl_steer = 0.0
            if event.index == orbit_tid: orbit_tid = -1; orbit_idle_t = 0.0
    elif event is InputEventScreenDrag:
        if event.index == whl_tid: whl_steer = clampf(-(event.position - radar.wheel_rect.get_center()).x / 72.0, -1.0, 1.0)
        elif event.index == orbit_tid: orbit_yaw -= event.relative.x * 0.007; orbit_pitch = clampf(orbit_pitch + event.relative.y * 0.005, 0.06, 0.85); orbit_idle_t = 0.0
        elif touches.has(event.index): touches[event.index] = event.position

func _rect_held(r: Rect2) -> bool:
    for p: Vector2 in touches.values():
        if r.has_point(p): return true
    return false

func _physics_process(delta: float) -> void:
    var l_h: bool = Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or (steer_mode == 0 and _rect_held(real_hud.left_rect))
    var r_h: bool = Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or (steer_mode == 0 and _rect_held(real_hud.right_rect))
    var g_h: bool = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or _rect_held(real_hud.gas_rect)
    var b_h: bool = Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or _rect_held(real_hud.brk_rect)
    var hb_h: bool = Input.is_key_pressed(KEY_SPACE) or _rect_held(real_hud.hb_rect)
    var hrn_h: bool = Input.is_key_pressed(KEY_H) or _rect_held(real_hud.icon_rects["horn"])
    real_hud.held_map = {"gas": g_h, "brk": b_h, "hb": hb_h, "left": l_h, "right": r_h, "horn": hrn_h}
    real_hud.ind_l = active_veh.ind_left; real_hud.ind_r = active_veh.ind_right
    real_hud.hazard = active_veh.hazard_on; real_hud.wipers = active_veh.wipers_on; real_hud.light_mode = active_veh.light_mode
    active_veh.set_horn(hrn_h); car.night_dim = (env_mgr.current_preset == 2)
    if absf(active_veh.linear_velocity.y - _prev_vy) > 1.8 and active_veh.car_audio: active_veh.car_audio.play_bump()
    _prev_vy = active_veh.linear_velocity.y
    if active_veh.car_audio: active_veh.car_audio.set_cockpit_muffle(active_veh.cam_mode == 2)
    var steer: float = (1.0 if l_h else 0.0) - (1.0 if r_h else 0.0)
    if steer_mode == 1 and whl_tid != -1: steer = whl_steer
    elif steer_mode == 2: steer = clampf(-Input.get_accelerometer().x * 0.22, -1.0, 1.0)
    radar.wheel_angle = lerpf(radar.wheel_angle, -steer * 1.4, clampf(delta * 10.0, 0.0, 1.0))
    var kmh: float = active_veh.drive_step(delta, steer, 1.0 if g_h else 0.0, 1.0 if b_h else 0.0, hb_h)
    var g_txt: String = "R" if active_veh.gear == -1 else ("N" if active_veh.gear == 0 else str(active_veh.gear))
    mode_btn.text = "GEAR: AUTO" if active_veh.auto_gear else "GEAR: MANUAL"
    var biome: String = world_stream.get_biome_name(active_veh.global_position)
    hud_lbl.text = "%d KMH | G:%s | SCR:%d | %s" % [int(kmh), g_txt, judge.score, biome]
    rpm_bar.value = active_veh.rpm; env_mgr.step(delta, qual_idx); bill_mgr.step(delta)
    active_veh.surface_grip_mult = world_stream.get_surface_grip(active_veh.global_position, 0.92 if env_mgr.current_preset == 3 else 0.15)
    var ev_msg: String = world_stream.step(delta, active_veh, kmh)
    if ev_msg != "": _show_toast(ev_msg)
    var amsg: String = acad.step(delta, active_veh, judge.score)
    if amsg != "": _show_toast(amsg)
    sig_mgr.step(delta, active_veh.global_position, kmh)
    judge.step(delta, active_veh, steer, biome, env_mgr.current_preset, traffic_ai.cars)
    hum_sys.step(delta, active_veh.global_position, kmh, hrn_h, qual_idx)
    traffic_ai.step(delta, active_veh.global_position, active_veh.light_mode, qual_idx)
    var n_txt: String = net_cli.step(delta, active_veh, is_bike)
    if net_cli.active: net_btn.text = n_txt
    if active_veh.fuel < 8.0 and not monet.panel.visible:
        monet.prompt_reward("FUEL_TANK", "LOW FUEL!", "Watch short ad for instant FREE Full Tank?", func(): active_veh.refuel(100.0); _show_toast("FULL TANK REFUELED!"))
    if toast_t > 0.0:
        toast_t -= delta
        if toast_t <= 0.0: toast_lbl.visible = false
    radar.veh_pos = active_veh.global_position; radar.veh_yaw = active_veh.rotation.y
    radar.fuel_pts = world_stream.hooks["fuel_pads"]; radar.sig_green = (sig_mgr.get_phase("NS") == 0)
    radar.has_tgt = not acad.active_lesson.is_empty(); radar.lesson_tgt = acad.get_target(); radar.queue_redraw()
    if active_veh.slip_amount > 0.36 and kmh > 14.0:
        var r_v: Vector3 = active_veh.global_transform.basis.x
        if is_bike: skid_pool.add_skid(0, bike.rear_wheel.get_contact_point() + Vector3(0, 0.025, 0), r_v, active_veh.slip_amount)
        else:
            skid_pool.add_skid(0, car.rear_wheels[0].get_contact_point() + Vector3(0, 0.025, 0), r_v, active_veh.slip_amount)
            skid_pool.add_skid(1, car.rear_wheels[1].get_contact_point() + Vector3(0, 0.025, 0), r_v, active_veh.slip_amount)
    else:
        skid_pool.clear_trail(0); skid_pool.clear_trail(1)
    _update_camera(delta, kmh)
func _update_camera(delta: float, kmh: float) -> void:
    shake_t += delta * 24.0
    var micro_y: float = sin(shake_t) * clampf(kmh / 180.0, 0.0, 1.0) * 0.008
    if active_veh.cam_mode == 2:
        var up_v: Vector3 = bike.body_root.global_transform.basis.y if is_bike else active_veh.global_transform.basis.y
        cam.global_position = active_veh.to_global(Vector3(0.0, 1.24 + micro_y, 0.08) if is_bike else Vector3(0.38, 1.12 + micro_y, -0.06))
        cam.look_at(active_veh.to_global(Vector3(0.0, 1.02, 16.0) if is_bike else Vector3(0.30, 0.99, 14.0)), up_v)
        cam.fov = 82.0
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
        var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pivot, desired, 1, [active_veh.get_rid()]))
        if not hit.is_empty(): desired = hit["position"] + (pivot - desired).normalized() * 0.45
        cam.global_position = cam.global_position.lerp(desired, clampf(delta * 10.0, 0.0, 1.0))
        cam.look_at(active_veh.global_position + Vector3(0, 1.05, 0), Vector3.UP)
        cam.fov = lerpf(58.0, 72.0, clampf(kmh / 160.0, 0.0, 1.0))
