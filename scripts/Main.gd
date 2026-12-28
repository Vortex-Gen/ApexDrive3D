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
const RealHudClass = preload("res://scripts/RealCarHud.gd")
const CamRigClass = preload("res://scripts/CameraRig.gd")
const VfxClass = preload("res://scripts/VfxPool.gd")
const WalkerClass = preload("res://scripts/PlayerWalker.gd")
const StoreClass = preload("res://scripts/GarageStoreUI.gd")
const JobsClass = preload("res://scripts/JobsManager.gd")
const SpecClass = preload("res://scripts/VehicleSpec.gd")

var world_stream; var car; var bike; var active_veh; var is_bike: bool = false; var walker
var env_mgr; var sig_mgr; var hum_sys; var traffic_ai; var skid_pool; var loc; var judge; var acad
var radar; var acad_ui; var real_hud; var cam_rig; var vfx_pool; var store_ui; var jobs_mgr
var net_cli; var upd; var bill_mgr; var monet; var prof_hud; var grade_mat: ShaderMaterial; var grade_rect: ColorRect
var last_lesson_idx: int = 0; var steer_mode: int = 0; var td_timer: float = 0.0; var td_id: String = ""
var cam: Camera3D; var sun: DirectionalLight3D; var world_env: WorldEnvironment
var hud_lbl: Label; var toast_lbl: Label; var toast_t: float = 0.0; var rpm_bar: ProgressBar
var menu_panel: Panel; var room_edit: LineEdit; var touches: Dictionary = {}; var pbr
var mode_btn: Button; var cam_btn: Button; var veh_btn: Button; var str_btn: Button
var orb_btn: Button; var env_btn: Button; var qual_btn: Button; var net_btn: Button
var sb_normal: StyleBoxFlat; var sb_pressed: StyleBoxFlat
var crash = preload("res://scripts/CrashFx.gd").new()
var whl_tid: int = -1; var whl_rot: float = 0.0; var whl_prev: float = 0.0; var _prev_vy: float = 0.0; var qual_idx: int = 1; var _radar_t: float = 0.0; var _last_muffle: int = -1; var _last_auto_g: int = -1

func _ready() -> void:
	pbr = PbrClass.new(); cam_rig = CamRigClass.new(); _setup_sky()
	world_stream = WorldClass.new(); world_stream.pbr = pbr; add_child(world_stream)
	car = CarClass.new(); car.pbr_ref = pbr; car.position = Vector3(-4.8, 1.1, -48); add_child(car)
	bike = BikeClass.new(); bike.pbr_ref = pbr; bike.position = Vector3(5, 1.1, -48); bike.freeze = true; bike.visible = false; add_child(bike); bike.collision_layer = 0; bike.collision_mask = 0; bike.contact_monitor = false
	var rp := ReflectionProbe.new(); rp.name = "EnvProbe"; rp.size = Vector3(110, 45, 110); rp.box_projection = false; rp.update_mode = ReflectionProbe.UPDATE_ONCE; rp.position = Vector3(0, 4, 0); add_child(rp)
	active_veh = car; walker = WalkerClass.new(); add_child(walker)
	cam = Camera3D.new(); cam.position = Vector3(-4.8, 4.0, -56.0); cam.near = 0.08; cam.far = 900.0; cam.fov = 60.0; cam.current = true; add_child(cam)
	env_mgr = EnvMgrClass.new(); add_child(env_mgr); env_mgr.setup(sun, world_env, pbr, cam)
	sig_mgr = SigMgrClass.new(); add_child(sig_mgr)
	hum_sys = HumSysClass.new(); hum_sys.signal_mgr = sig_mgr; hum_sys.env_mgr = env_mgr; add_child(hum_sys)
	traffic_ai = TrafficClass.new(); traffic_ai.signal_mgr = sig_mgr; traffic_ai.env_mgr = env_mgr; traffic_ai.pbr = pbr; add_child(traffic_ai)
	skid_pool = SkidClass.new(); add_child(skid_pool); vfx_pool = VfxClass.new(); add_child(vfx_pool)
	car.impact_hit.connect(_on_veh_impact)
	bike.impact_hit.connect(_on_veh_impact)
	loc = LocClass.new(); add_child(loc)
	car.apply_tuning(loc.get_tuning(car.spec_id)); bike.apply_tuning(loc.get_tuning(bike.spec_id))
	judge = JudgeClass.new(); acad = AcadClass.new(); add_child(acad)
	jobs_mgr = JobsClass.new(); add_child(jobs_mgr); net_cli = NetClass.new(); add_child(net_cli)
	upd = UpdClass.new(); add_child(upd); bill_mgr = BillClass.new(); add_child(bill_mgr); bill_mgr.setup(world_stream.bm.billboard_mat)
	monet = MonetClass.new(); add_child(monet)
	upd.update_found.connect(func(v, _n, _u): _show_toast("UPDATE v%s READY ON GITHUB!" % v))
	sig_mgr.red_light_jumped.connect(func(): judge.record_violation("red_light", 25))
	judge.infraction.connect(func(cid, _p): _show_toast(loc.tr_key(cid)); loc.play_cue(cid))
	acad.lesson_finished.connect(func(ok, sc, tk, rw): loc.coins += rw; loc.xp += rw; loc.save_all(); acad_ui.show_result(ok, sc, tk, rw, judge.log_items))
	jobs_mgr.job_finished.connect(func(t, c, x): loc.coins += c; loc.xp += x; loc.save_all(); _show_toast("%s +%dC +%dXP" % [t, c, x]))
	get_viewport().size_changed.connect(_on_resize); _setup_hud(); _apply_quality(1)
	steer_mode = 1; radar.wheel_mode = true; real_hud.steer_mode = 1; str_btn.text = "STR: WHL"
	var ex = preload("res://scripts/Extras.gd").new(); real_hud.get_parent().add_child(ex); ex.setup(self)
	var up = preload("res://scripts/Upgrade.gd").new(); add_child(up); up.setup(self)
	add_child(crash); hud_lbl.get_parent().visible = false
	for n in real_hud.get_parent().get_children():
		if n is Button: real_hud.iconize(n)

func _on_veh_impact(st: float, pos: Vector3) -> void:
	cam_rig.add_trauma(st)
	vfx_pool.spawn_impact(pos, st)
	if active_veh and active_veh.car_audio:
		active_veh.car_audio.play_bump()

func _setup_sky() -> void:
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 36, 0); sun.light_color = Color(1.0, 0.96, 0.88); sun.light_energy = 1.28
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 85.0; sun.directional_shadow_blend_splits = true; sun.shadow_bias = 0.10; sun.shadow_normal_bias = 2.4; add_child(sun)
	var sky_mat := ShaderMaterial.new(); sky_mat.shader = preload("res://shaders/sky_clouds.gdshader")
	var sky := Sky.new(); sky.sky_material = sky_mat; var env := Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = 0.84; env.ambient_light_energy = 1.12
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.03; env.tonemap_white = 5.5; env.glow_enabled = false
	env.glow_intensity = 0.30; env.glow_bloom = 0.08; env.glow_hdr_threshold = 1.05; env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.68, 0.80, 0.90); env.fog_density = 0.0012; env.fog_sky_affect = 0.28
	world_env = WorldEnvironment.new(); world_env.environment = env; add_child(world_env)

func _on_resize() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if real_hud: real_hud.setup_layout(vp)
	if radar: radar.wheel_rect = Rect2(20, vp.y - 290, 270, 270)
func _apply_quality(idx: int) -> void:
	qual_idx = idx
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if idx == 0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = [40.0, 70.0, 110.0][idx]
	sun.shadow_blur = [0.0, 0.8, 1.4][idx]
	if world_env and world_env.environment: world_env.environment.glow_enabled = false
	get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X][idx]
	var rp := get_node_or_null("EnvProbe") as ReflectionProbe
	if rp: rp.visible = (idx >= 1)
	if grade_rect: grade_rect.visible = (idx >= 1)
	if grade_mat:
		grade_mat.set_shader_parameter("bloom_strength", [0.0, 0.0, 0.24][idx])
		grade_mat.set_shader_parameter("blur_enable", 1.0 if idx == 2 else 0.0)
	if qual_btn: qual_btn.text = "QUAL: %s" % ["LOW", "MED", "HIGH"][idx]
func _show_toast(msg: String) -> void: toast_lbl.text = msg; toast_lbl.visible = true; toast_t = 2.6
func _make_style(bg: Color, border: Color, bw: int = 2, rad: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = border; s.set_border_width_all(bw); s.set_corner_radius_all(rad); return s
func _make_tap_btn(parent: Node, txt: String, pos: Vector2, sz: Vector2, cb: Callable) -> Button:
	var b := Button.new(); b.text = txt; b.position = pos; b.size = sz; b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14); b.add_theme_color_override("font_color", Color(0.92, 0.95, 0.98))
	b.add_theme_stylebox_override("normal", sb_normal); b.add_theme_stylebox_override("hover", sb_normal); b.add_theme_stylebox_override("pressed", sb_pressed)
	b.pressed.connect(cb); parent.add_child(b); return b

func _equip_vehicle(want_bike: bool, id: String, spawn_move: bool = false) -> void:
	if walker.active: walker.set_active(false); real_hud.on_foot = false; radar.wheel_mode = (steer_mode == 1)
	var old_p: Vector3 = active_veh.global_position + Vector3(0, 0.3, 0); var old_r := Vector3(0, active_veh.rotation.y, 0)
	active_veh.set_horn(false); active_veh.engine_force = 0.0; active_veh.brake = 0.0; active_veh.steering = 0.0; active_veh.freeze = true; active_veh.visible = false; active_veh.collision_layer = 0; active_veh.collision_mask = 0; active_veh.contact_monitor = false; active_veh.linear_velocity = Vector3.ZERO; active_veh.angular_velocity = Vector3.ZERO
	is_bike = want_bike; active_veh = bike if is_bike else car
	active_veh.apply_spec(id); active_veh.apply_tuning(loc.get_tuning(id))
	if not spawn_move: active_veh.position = old_p; active_veh.rotation = old_r
	active_veh.collision_layer = 2; active_veh.collision_mask = 1 | 2; active_veh.contact_monitor = true; active_veh.max_contacts_reported = 4; active_veh.linear_velocity = Vector3.ZERO; active_veh.angular_velocity = Vector3.ZERO; active_veh.engine_force = 0.0; active_veh.brake = 0.0; active_veh.steering = 0.0; active_veh._prev_vel = Vector3.ZERO; active_veh._hit_cd = 0.55; _prev_vy = 0.0; active_veh.sleeping = false; active_veh.freeze = false; active_veh.visible = true; active_veh.reset_physics_interpolation()
	_last_muffle = -1; veh_btn.text = "BIKE" if is_bike else "CAR"; veh_btn.queue_redraw(); rpm_bar.max_value = active_veh.max_rpm; cam_btn.text = ["CHASE", "HOOD", "COCKPIT"][active_veh.cam_mode]; cam_btn.queue_redraw()

func _toggle_walk() -> void:
	if not walker.active:
		active_veh.set_horn(false); active_veh.brake = 35.0; active_veh.engine_force = 0.0
		walker.set_active(true, active_veh.to_global(Vector3(1.7, 0.1, 0.0)), active_veh.rotation.y)
		real_hud.on_foot = true; radar.wheel_mode = false; whl_tid = -1; whl_rot = 0.0; _show_toast("ON FOOT: WALK TO CAR/BIKE OR SHOWROOM")
	else:
		var d: float = walker.global_position.distance_to(active_veh.global_position)
		if d < 6.0: walker.set_active(false); real_hud.on_foot = false; radar.wheel_mode = (steer_mode == 1)
		else: _show_toast("WALK CLOSER TO VEHICLE (%.0fm)" % d)

func _teleport_veh(pos: Vector3, rot_y: float = 0.0) -> void:
	world_stream.ensure_chunk_at(pos)
	active_veh.linear_velocity = Vector3.ZERO; active_veh.angular_velocity = Vector3.ZERO
	active_veh.engine_force = 0.0; active_veh.brake = 0.0; active_veh.steering = 0.0; active_veh._prev_vel = Vector3.ZERO; active_veh._hit_cd = 0.55; _prev_vy = 0.0; active_veh.sleeping = false; active_veh.position = pos; active_veh.rotation = Vector3(0, rot_y, 0); active_veh.reset_physics_interpolation()

func _start_lesson(idx: int) -> void:
	last_lesson_idx = idx; jobs_mgr.stop_job(); var l: Dictionary = acad.start_lesson(idx)
	world_stream.ensure_chunk_at(l["spawn"])
	_equip_vehicle(l["veh"] == "BIKE", bike.spec_id if l["veh"] == "BIKE" else car.spec_id, true)
	_teleport_veh(l["spawn"], float(l["rot"]))
	car.selector = "D"; env_mgr.apply_preset(l["env"]); env_btn.text = env_mgr.NAMES[l["env"]]; judge.reset(); _show_toast(loc.tr_key(l["key"]))

func _setup_hud() -> void:
	var gcl := CanvasLayer.new(); gcl.layer = 1; add_child(gcl)
	var gr := ColorRect.new(); grade_rect = gr; gr.set_anchors_preset(Control.PRESET_FULL_RECT); gr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade_mat = ShaderMaterial.new(); grade_mat.shader = preload("res://shaders/grade_post.gdshader"); gr.material = grade_mat; gcl.add_child(gr)
	var cl := CanvasLayer.new(); cl.layer = 2; add_child(cl); var vp: Vector2 = get_viewport().get_visible_rect().size
	real_hud = RealHudClass.new(); real_hud.setup_layout(vp); cl.add_child(real_hud)
	radar = RadarClass.new(); radar.set_anchors_preset(Control.PRESET_FULL_RECT); radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar.wheel_rect = Rect2(20, vp.y - 290, 270, 270); cl.add_child(radar)
	prof_hud = ProfClass.new(); prof_hud.world_ref = world_stream; cl.add_child(prof_hud)
	sb_normal = _make_style(Color(0.05, 0.07, 0.11, 0.78), Color(0.32, 0.65, 0.90, 0.45), 2, 12)
	sb_pressed = _make_style(Color(0.12, 0.28, 0.44, 0.90), Color(0.45, 0.88, 1.0, 0.88), 2, 12)
	var top_bar := Panel.new(); top_bar.position = Vector2(22, 14); top_bar.size = Vector2(520, 52); top_bar.add_theme_stylebox_override("panel", sb_normal); cl.add_child(top_bar)
	hud_lbl = Label.new(); hud_lbl.position = Vector2(14, 6); hud_lbl.add_theme_font_size_override("font_size", 17); top_bar.add_child(hud_lbl)
	rpm_bar = ProgressBar.new(); rpm_bar.position = Vector2(14, 36); rpm_bar.size = Vector2(492, 8); rpm_bar.min_value = 0.0; rpm_bar.max_value = active_veh.max_rpm; rpm_bar.show_percentage = false
	rpm_bar.add_theme_stylebox_override("fill", _make_style(Color(0.22, 0.82, 1.0, 0.95), Color(0, 0, 0, 0), 0, 4)); top_bar.add_child(rpm_bar)
	toast_lbl = Label.new(); toast_lbl.position = Vector2(vp.x * 0.5 - 260, 122); toast_lbl.size = Vector2(520, 36)
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; toast_lbl.add_theme_font_size_override("font_size", 20); toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.25)); toast_lbl.visible = false; cl.add_child(toast_lbl)
	_make_tap_btn(cl, "MENU", Vector2(vp.x - 100, 16), Vector2(80, 44), func(): menu_panel.visible = not menu_panel.visible)
	cam_btn = _make_tap_btn(cl, "CHASE", Vector2(vp.x - 196, 16), Vector2(88, 44), func(): active_veh.cam_mode = (active_veh.cam_mode + 1) % 3; cam_btn.text = ["CHASE", "HOOD", "COCKPIT"][active_veh.cam_mode]; cam_btn.queue_redraw())
	veh_btn = _make_tap_btn(cl, "CAR", Vector2(vp.x - 272, 16), Vector2(68, 44), func(): _equip_vehicle(not is_bike, bike.spec_id if not is_bike else car.spec_id))
	_make_tap_btn(cl, "STORE", Vector2(vp.x - 364, 16), Vector2(84, 44), func(): store_ui.open_store(is_bike, car.spec_id, bike.spec_id))
	_make_tap_btn(cl, "ACADEMY", Vector2(vp.x - 468, 16), Vector2(96, 44), func(): acad_ui.refresh_labels(); acad_ui.lessons_panel.visible = true)
	_make_tap_btn(cl, "G+", Vector2(vp.x - 160, 70), Vector2(64, 42), func(): active_veh.shift_up())
	_make_tap_btn(cl, "G-", Vector2(vp.x - 88, 70), Vector2(64, 42), func(): active_veh.shift_down())
	_build_menu_and_modals(cl, vp)

func _build_menu_and_modals(cl: CanvasLayer, vp: Vector2) -> void:
	menu_panel = Panel.new(); menu_panel.position = Vector2(vp.x - 348, 122); menu_panel.size = Vector2(328, 495); menu_panel.add_theme_stylebox_override("panel", sb_normal); menu_panel.visible = false; cl.add_child(menu_panel)
	env_btn = _make_tap_btn(menu_panel, "DAY CLEAR", Vector2(14, 14), Vector2(144, 40), func(): env_btn.text = env_mgr.cycle_preset())
	mode_btn = _make_tap_btn(menu_panel, "GEAR: AUTO", Vector2(168, 14), Vector2(144, 40), func(): active_veh.auto_gear = not active_veh.auto_gear)
	str_btn = _make_tap_btn(menu_panel, "STR: BTN", Vector2(14, 62), Vector2(144, 40), _on_steer_mode_tap)
	orb_btn = _make_tap_btn(menu_panel, "ORB: AUTO", Vector2(168, 62), Vector2(144, 40), func(): cam_rig.orbit_locked = not cam_rig.orbit_locked; orb_btn.text = "ORB: LOCK" if cam_rig.orbit_locked else "ORB: AUTO")
	qual_btn = _make_tap_btn(menu_panel, "QUAL: MED", Vector2(14, 110), Vector2(144, 40), func(): _apply_quality((qual_idx + 1) % 3))
	net_btn = _make_tap_btn(menu_panel, "NET: OFF", Vector2(168, 110), Vector2(144, 40), func(): net_cli.set_room(room_edit.text); net_btn.text = net_cli.toggle_online())
	room_edit = LineEdit.new(); room_edit.text = "apex_cruise_v1"; room_edit.placeholder_text = "FRIEND ROOM CODE"; room_edit.position = Vector2(14, 158); room_edit.size = Vector2(298, 36); menu_panel.add_child(room_edit)
	_make_tap_btn(menu_panel, "JOB: TAXI", Vector2(14, 204), Vector2(144, 40), func(): menu_panel.visible = false; _show_toast(jobs_mgr.start_job("TAXI")))
	_make_tap_btn(menu_panel, "JOB: CARGO", Vector2(168, 204), Vector2(144, 40), func(): menu_panel.visible = false; _show_toast(jobs_mgr.start_job("CARGO")))
	_make_tap_btn(menu_panel, "JOB: DRAG", Vector2(14, 252), Vector2(144, 40), func(): menu_panel.visible = false; _show_toast(jobs_mgr.start_job("DRAG")))
	_make_tap_btn(menu_panel, "JOB: POLICE", Vector2(168, 252), Vector2(144, 40), func(): menu_panel.visible = false; _equip_vehicle(false, "POLICE"); _show_toast(jobs_mgr.start_job("POLICE")))
	_make_tap_btn(menu_panel, "LANG", Vector2(14, 300), Vector2(144, 40), func(): menu_panel.visible = false; acad_ui.lang_panel.visible = true)
	_make_tap_btn(menu_panel, "QA FPS", Vector2(168, 300), Vector2(144, 40), func(): prof_hud.visible = not prof_hud.visible)
	_make_tap_btn(menu_panel, "RESET CAR", Vector2(14, 348), Vector2(144, 40), func(): _teleport_veh(Vector3(-4.8, 1.2, -48), 0.0))
	_make_tap_btn(menu_panel, "TP: CITY", Vector2(14, 396), Vector2(144, 40), func(): _teleport_veh(Vector3(-4.8, 1.2, -520), 0.0); menu_panel.visible = false)
	_make_tap_btn(menu_panel, "TP: GHATS", Vector2(168, 396), Vector2(144, 40), func(): _teleport_veh(Vector3(500, 1.2, 265), 0.0); menu_panel.visible = false)
	_make_tap_btn(menu_panel, "CLOSE", Vector2(168, 348), Vector2(144, 40), func(): menu_panel.visible = false)
	store_ui = StoreClass.new(); add_child(store_ui); store_ui.setup(loc)
	store_ui.vehicle_picked.connect(func(ib, id): _equip_vehicle(ib, id))
	store_ui.tuning_changed.connect(func(id, t):
		if active_veh.spec_id == id: active_veh.apply_tuning(t)
	)
	store_ui.test_drive_req.connect(func(ib, id): monet.request_rewarded("TEST_DRIVE", func(): td_id = id; td_timer = 900.0; _equip_vehicle(ib, id); _show_toast("15-MIN TEST DRIVE ACTIVE!")))
	acad_ui = AcadUIClass.new(); add_child(acad_ui); acad_ui.setup(loc)
	acad_ui.language_picked.connect(func(c): loc.set_language(c); acad_ui.refresh_labels())
	acad_ui.lesson_picked.connect(func(idx): _start_lesson(idx))
	acad_ui.free_roam_picked.connect(func(): acad.stop_lesson(); judge.reset())
	acad_ui.reward_retry_req.connect(func(): monet.request_rewarded("EXAM_RETRY", func(): _start_lesson(last_lesson_idx)))
	acad_ui.reward_double_req.connect(func(c): monet.request_rewarded("DOUBLE_COINS", func(): loc.coins += c; loc.save_all(); _show_toast("+%d BONUS COINS!" % c)))

func _on_steer_mode_tap() -> void:
	steer_mode = (steer_mode + 1) % 3; str_btn.text = ["STR: BTN", "STR: WHL", "STR: TILT"][steer_mode]
	radar.wheel_mode = (steer_mode == 1); real_hud.steer_mode = steer_mode

func _is_ui_zone(pos: Vector2) -> bool:
	if pos.y < 126.0 or (menu_panel.visible and menu_panel.get_rect().has_point(pos)): return true
	if steer_mode == 1 and radar.wheel_rect.grow(14.0).has_point(pos): return true
	for r: Rect2 in [real_hud.gas_rect, real_hud.brk_rect, real_hud.hb_rect, real_hud.eng_rect, real_hud.nos_rect]:
		if r.grow(10.0).has_point(pos): return true
	if (steer_mode == 0 or walker.active) and (real_hud.left_rect.grow(10.0).has_point(pos) or real_hud.right_rect.grow(10.0).has_point(pos)): return true
	return false

func _handle_icon_tap(pos: Vector2) -> bool:
	if real_hud.walk_rect.has_point(pos): _toggle_walk(); return true
	if walker.active: return false
	if real_hud.eng_rect.has_point(pos): active_veh.toggle_engine(); return true
	if real_hud.show_sel:
		for k in real_hud.sel_rects:
			if (real_hud.sel_rects[k] as Rect2).has_point(pos):
				var m: String = car.set_selector(k)
				if m != "": _show_toast(m)
				return true
	var ir: Dictionary = real_hud.icon_rects
	if (ir["ind_l"] as Rect2).has_point(pos): active_veh.ind_left = not active_veh.ind_left; active_veh.ind_right = false if active_veh.ind_left else active_veh.ind_right; return true
	if (ir["ind_r"] as Rect2).has_point(pos): active_veh.ind_right = not active_veh.ind_right; active_veh.ind_left = false if active_veh.ind_right else active_veh.ind_left; return true
	if (ir["lights"] as Rect2).has_point(pos): active_veh.toggle_lights(); return true
	if (ir["hazard"] as Rect2).has_point(pos): active_veh.toggle_hazard(); return true
	if (ir["wiper"] as Rect2).has_point(pos): active_veh.toggle_wipers(); return true
	return false

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F: _toggle_walk()
	if event is InputEventScreenTouch:
		if event.pressed:
			if _handle_icon_tap(event.position): return
			if steer_mode == 1 and not walker.active and radar.wheel_rect.grow(16.0).has_point(event.position):
				whl_tid = event.index; whl_prev = (event.position - radar.wheel_rect.get_center()).angle()
			elif _is_ui_zone(event.position): touches[event.index] = event.position
			elif cam_rig.orbit_tid == -1: cam_rig.orbit_tid = event.index; cam_rig.orbit_idle_t = 0.0
		else:
			touches.erase(event.index)
			if event.index == whl_tid: whl_tid = -1
			if event.index == cam_rig.orbit_tid: cam_rig.orbit_tid = -1; cam_rig.orbit_idle_t = 0.0
	elif event is InputEventScreenDrag:
		if event.index == whl_tid: _turn_wheel(event.position)
		elif event.index == cam_rig.orbit_tid:
			if active_veh.cam_mode == 2 and not walker.active:
				cam_rig.cockpit_yaw = clampf(cam_rig.cockpit_yaw - event.relative.x * 0.006, -1.35, 1.35)
				cam_rig.cockpit_pitch = clampf(cam_rig.cockpit_pitch - event.relative.y * 0.005, -0.35, 0.45)
			else:
				cam_rig.orbit_yaw -= event.relative.x * 0.007; cam_rig.orbit_pitch = clampf(cam_rig.orbit_pitch + event.relative.y * 0.005, 0.06, 0.85); cam_rig.orbit_idle_t = 0.0
		elif touches.has(event.index): touches[event.index] = event.position

func _turn_wheel(pos: Vector2) -> void:
	var v: Vector2 = pos - radar.wheel_rect.get_center()
	if v.length() < 18.0: return
	var a: float = v.angle()
	whl_rot = clampf(whl_rot + wrapf(a - whl_prev, -PI, PI), -2.4, 2.4)
	whl_prev = a

func _pedal(r: Rect2) -> float:
	var best: float = 0.0
	for p: Vector2 in touches.values():
		if r.has_point(p): best = maxf(best, clampf((r.end.y - p.y) / (r.size.y * 0.75), 0.25, 1.0))
	return best

func _rect_held(r: Rect2) -> bool:
	for p: Vector2 in touches.values():
		if r.has_point(p): return true
	return false

func _physics_process(delta: float) -> void:
	if td_timer > 0.0:
		td_timer -= delta
		if td_timer <= 0.0 and active_veh.spec_id == td_id and not loc.is_unlocked(td_id):
			_equip_vehicle(false, "SEDAN"); _show_toast("TEST DRIVE ENDED! BUY IN STORE")
	var l_h: bool = Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or ((steer_mode == 0 or walker.active) and _rect_held(real_hud.left_rect))
	var r_h: bool = Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or ((steer_mode == 0 or walker.active) and _rect_held(real_hud.right_rect))
	var g_h: bool = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or _rect_held(real_hud.gas_rect)
	var b_h: bool = Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or _rect_held(real_hud.brk_rect)
	var hb_h: bool = Input.is_key_pressed(KEY_SPACE) or _rect_held(real_hud.hb_rect)
	var nos_h: bool = Input.is_key_pressed(KEY_SHIFT) or _rect_held(real_hud.nos_rect)
	var hrn_h: bool = Input.is_key_pressed(KEY_H) or _rect_held(real_hud.icon_rects["horn"])
	if Input.is_key_pressed(KEY_E) and not walker.active: active_veh.engine_running = true
	var steer: float = (1.0 if l_h else 0.0) - (1.0 if r_h else 0.0)
	crash.step(active_veh, cam, delta)
	if walker.active:
		walker.step_walk(delta, steer, 1.0 if g_h else (-1.0 if b_h else 0.0), hb_h)
		real_hud.held_map = {"gas": g_h, "brk": b_h, "hb": hb_h, "left": l_h, "right": r_h, "horn": false, "nos": false}
		env_mgr.step(delta, qual_idx); bill_mgr.step(delta); hum_sys.step(delta, walker.global_position, 0.0, false, qual_idx)
		cam_rig.update_walker_cam(cam, walker, delta); return
	var probe := get_node_or_null("EnvProbe") as Node3D
	if probe and probe.global_position.distance_squared_to(active_veh.global_position) > 2500.0: probe.global_position = active_veh.global_position + Vector3(0, 4.0, 0)
	active_veh.nos_active = nos_h; active_veh.set_horn(hrn_h)
	if not is_bike: car.night_dim = (env_mgr.current_preset == 2)
	if absf(active_veh.linear_velocity.y - _prev_vy) > 1.8 and active_veh.car_audio: active_veh.car_audio.play_bump()
	_prev_vy = active_veh.linear_velocity.y
	var mf_i: int = 1 if active_veh.cam_mode == 2 else 0
	if active_veh.car_audio and mf_i != _last_muffle: _last_muffle = mf_i; active_veh.car_audio.set_cockpit_muffle(mf_i == 1)
	if steer_mode == 1:
		if whl_tid == -1: whl_rot = move_toward(whl_rot, 0.0, delta * (2.0 + minf(active_veh.linear_velocity.length() * 0.25, 4.0)))
		if not (l_h or r_h): steer = -whl_rot / 2.4
	elif steer_mode == 2: steer = clampf(-Input.get_accelerometer().x * 0.22, -1.0, 1.0)
	radar.wheel_angle = lerpf(radar.wheel_angle, -steer * 2.4, clampf(delta * 10.0, 0.0, 1.0))
	var kmh: float = active_veh.drive_step(delta, steer, maxf(_pedal(real_hud.gas_rect), 1.0 if g_h and not _rect_held(real_hud.gas_rect) else 0.0), maxf(_pedal(real_hud.brk_rect), 1.0 if b_h and not _rect_held(real_hud.brk_rect) else 0.0), hb_h)
	var g_txt: String = "R" if active_veh.gear == -1 else ("N" if active_veh.gear == 0 else str(active_veh.gear))
	var ag_i: int = 1 if active_veh.auto_gear else 0
	if ag_i != _last_auto_g: _last_auto_g = ag_i; mode_btn.text = "GEAR: AUTO" if active_veh.auto_gear else "GEAR: MANUAL"
	var cur_biome: String = world_stream.get_biome_name(active_veh.global_position)
	if hud_lbl.get_parent().visible: hud_lbl.text = "%d KMH | G:%s | %dC | %s" % [int(kmh), g_txt, loc.coins, cur_biome]
	rpm_bar.value = active_veh.rpm
	if grade_mat: grade_mat.set_shader_parameter("speed_norm", clampf(kmh / 180.0, 0.0, 1.0))
	env_mgr.step(delta, qual_idx); bill_mgr.step(delta)
	real_hud.held_map = {"gas": g_h, "brk": b_h, "hb": hb_h, "left": l_h, "right": r_h, "horn": hrn_h, "nos": nos_h}
	real_hud.show_sel = not is_bike and not menu_panel.visible; real_hud.selector = car.selector
	real_hud.gas_amt = _pedal(real_hud.gas_rect); real_hud.brk_amt = _pedal(real_hud.brk_rect)
	real_hud.fuel = active_veh.fuel; real_hud.engine_on = active_veh.engine_running; real_hud.nos_fuel = active_veh.nos_fuel
	real_hud.ind_l = active_veh.ind_left; real_hud.ind_r = active_veh.ind_right; real_hud.hazard = active_veh.hazard_on; real_hud.wipers = active_veh.wipers_on
	real_hud.light_mode = active_veh.light_mode; real_hud.kmh = kmh; real_hud.rpm = active_veh.rpm; real_hud.max_rpm = active_veh.max_rpm; real_hud.gear_str = g_txt; real_hud.coins = loc.coins; real_hud.biome_str = cur_biome
	active_veh.surface_grip_mult = world_stream.get_surface_grip(active_veh.global_position, 0.92 if env_mgr.current_preset == 3 else 0.15)
	vfx_pool.step_vfx(active_veh, is_bike, active_veh.surface_grip_mult, kmh, qual_idx)
	for msg in [world_stream.step(delta, active_veh, kmh), acad.step(delta, active_veh, judge.score), jobs_mgr.step(delta, active_veh, kmh)]:
		if msg != "": _show_toast(msg)
	sig_mgr.step(delta, active_veh.global_position, kmh); judge.step(delta, active_veh, steer, cur_biome, env_mgr.current_preset, traffic_ai.cars)
	hum_sys.step(delta, active_veh.global_position, kmh, hrn_h, qual_idx); traffic_ai.step(delta, active_veh.global_position, active_veh.light_mode, qual_idx)
	var n_txt: String = net_cli.step(delta, active_veh, is_bike)
	if net_cli.active: net_btn.text = n_txt
	if active_veh.fuel < 8.0 and not monet.panel.visible:
		monet.prompt_reward("FUEL_TANK", "LOW FUEL!", "Watch short ad for instant FREE Full Tank?", func(): active_veh.refuel(100.0); _show_toast("FULL TANK REFUELED!"))
	if toast_t > 0.0:
		toast_t -= delta
		if toast_t <= 0.0: toast_lbl.visible = false
	_radar_t += delta
	if _radar_t >= 0.05:
		_radar_t = 0.0
		var tgt_v: Vector3 = acad.get_target() if not acad.active_lesson.is_empty() else jobs_mgr.get_target()
		radar.veh_pos = active_veh.global_position; radar.veh_yaw = active_veh.rotation.y; radar.fuel_pts = world_stream.hooks["fuel_pads"]
		radar.sig_green = (sig_mgr.get_phase("NS") == 0); radar.has_tgt = (tgt_v != Vector3.ZERO); radar.lesson_tgt = tgt_v; radar.queue_redraw()
	if active_veh.slip_amount > 0.36 and kmh > 14.0:
		var r_v: Vector3 = active_veh.global_transform.basis.x
		if is_bike and bike.rear_wheel.is_in_contact(): skid_pool.add_skid(0, bike.rear_wheel.get_contact_point() + Vector3(0, 0.025, 0), r_v, active_veh.slip_amount)
		elif not is_bike and car.rear_wheels[0].is_in_contact():
			skid_pool.add_skid(0, car.rear_wheels[0].get_contact_point() + Vector3(0, 0.025, 0), r_v, active_veh.slip_amount)
			skid_pool.add_skid(1, car.rear_wheels[1].get_contact_point() + Vector3(0, 0.025, 0), r_v, active_veh.slip_amount)
	else: skid_pool.clear_trail(0); skid_pool.clear_trail(1)
	cam_rig.update_cam(cam, active_veh, bike, is_bike, delta, kmh, get_world_3d().direct_space_state, crash.shake_off)
