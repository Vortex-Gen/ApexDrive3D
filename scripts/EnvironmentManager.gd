extends Node

enum Preset { DAY_CLEAR, GOLDEN_SUNSET, NIGHT_CITY, MONSOON_RAIN, DENSE_FOG, AUTO_CYCLE }
const NAMES := ["DAY CLEAR", "SUNSET", "NIGHT CITY", "MONSOON", "DENSE FOG", "AUTO CYCLE"]

var current_preset: int = Preset.DAY_CLEAR
var auto_cycle: bool = false
var time_of_day: float = 0.34
var cycle_speed: float = 0.008
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
var vol_mat: ShaderMaterial
var vol_mesh: MeshInstance3D
var pbr
var rain_pts: CPUParticles3D
var flash_t: float = 0.0
var _cam_ref: Camera3D

func setup(sun_node: DirectionalLight3D, world_env: WorldEnvironment, pbr_ref, cam_node: Camera3D) -> void:
	sun = sun_node
	env = world_env.environment
	sky_mat = env.sky.sky_material as ShaderMaterial
	pbr = pbr_ref
	_cam_ref = cam_node
	sun.shadow_blur = 1.6
	sun.shadow_opacity = 0.88
	_build_volumetric_quad()
	_build_rain_pool()
	apply_preset(Preset.DAY_CLEAR)

func _build_volumetric_quad() -> void:
	vol_mat = ShaderMaterial.new()
	vol_mat.shader = preload("res://shaders/atmosphere_vol.gdshader")
	vol_mesh = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.0, 2.0)
	vol_mesh.mesh = qm
	vol_mesh.material_override = vol_mat
	vol_mesh.extra_cull_margin = 16384.0
	vol_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _cam_ref:
		_cam_ref.add_child(vol_mesh)
	else:
		add_child(vol_mesh)

func _build_rain_pool() -> void:
	rain_pts = CPUParticles3D.new()
	rain_pts.amount = 110
	rain_pts.lifetime = 0.58
	rain_pts.emitting = false
	rain_pts.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_pts.emission_box_extents = Vector3(13.0, 0.5, 17.0)
	rain_pts.direction = Vector3(-0.15, -1.0, -0.25)
	rain_pts.spread = 4.0
	rain_pts.initial_velocity_min = 18.0
	rain_pts.initial_velocity_max = 24.0
	var bm := BoxMesh.new()
	bm.size = Vector3(0.018, 0.95, 0.018)
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.78, 0.88, 1.0, 0.34)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = rm
	rain_pts.mesh = bm
	add_child(rain_pts)

func cycle_preset() -> String:
	if auto_cycle:
		auto_cycle = false
		apply_preset(Preset.DAY_CLEAR)
		return NAMES[Preset.DAY_CLEAR]
	var nxt: int = (current_preset + 1) % NAMES.size()
	apply_preset(nxt)
	return NAMES[nxt]

func apply_preset(idx: int) -> void:
	if idx == Preset.AUTO_CYCLE:
		auto_cycle = true
		time_of_day = 0.25
		_apply_cycle_frame(0.0)
		return
	auto_cycle = false
	current_preset = idx
	var presets := {
		Preset.DAY_CLEAR:     [Vector3(-42, 36, 0), Color(1.0, 0.96, 0.88), 1.28, Color(0.14, 0.38, 0.78), Color(0.68, 0.80, 0.90), 0.42, 0.10, 0.0012, 0.12, 1.0, 0.18, 0.0, 0.0, 0.22],
		Preset.GOLDEN_SUNSET: [Vector3(-9, 58, 0), Color(1.0, 0.56, 0.24), 1.30, Color(0.11, 0.16, 0.38), Color(1.0, 0.44, 0.18), 0.56, 0.28, 0.0023, 0.22, 0.82, 0.48, 0.85, 0.18, 0.48],
		Preset.NIGHT_CITY:    [Vector3(-26, -38, 0), Color(0.42, 0.60, 0.96), 0.36, Color(0.015, 0.03, 0.08), Color(0.07, 0.11, 0.22), 0.38, 0.78, 0.0026, 0.38, 0.28, 0.35, 1.0, 1.0, 0.10],
		Preset.MONSOON_RAIN:  [Vector3(-34, 26, 0), Color(0.62, 0.72, 0.86), 0.55, Color(0.14, 0.19, 0.27), Color(0.32, 0.39, 0.48), 0.96, 0.88, 0.0058, 0.96, 0.48, 0.90, 1.0, 0.0, 0.12],
		Preset.DENSE_FOG:     [Vector3(-28, 42, 0), Color(0.84, 0.88, 0.92), 0.72, Color(0.46, 0.52, 0.58), Color(0.70, 0.74, 0.78), 0.88, 0.40, 0.0155, 0.52, 0.62, 0.28, 0.85, 0.0, 0.20],
	}
	var cfg: Array = presets[idx]
	_apply_atmosphere(cfg[0], cfg[1], cfg[2], cfg[3], cfg[4], cfg[5], cfg[6], cfg[7], cfg[8], cfg[9], cfg[10], cfg[11], cfg[12], cfg[13])
	rain_pts.emitting = (idx == Preset.MONSOON_RAIN)

func _apply_atmosphere(rot: Vector3, sun_c: Color, sun_e: float, zen: Color, hor: Color, cov: float, dk: float, fog_d: float, wet: float, slum: float, wnd: float, lamp_on: float, stars: float, rays: float) -> void:
	sun.rotation_degrees = rot
	sun.light_color = sun_c
	sun.light_energy = sun_e
	sky_mat.set_shader_parameter("zenith_col", zen)
	sky_mat.set_shader_parameter("horizon_col", hor)
	sky_mat.set_shader_parameter("sun_tint", sun_c)
	sky_mat.set_shader_parameter("cloud_cover", cov)
	sky_mat.set_shader_parameter("cloud_darkness", dk)
	sky_mat.set_shader_parameter("star_intensity", stars)
	env.fog_light_color = hor
	env.fog_density = fog_d
	env.fog_sky_affect = lerpf(0.24, 0.74, clampf(fog_d / 0.015, 0.0, 1.0))
	env.ambient_light_energy = lerpf(0.52, 1.12, clampf(slum, 0.0, 1.0))
	pbr.asphalt_mat.set_shader_parameter("wetness", wet)
	pbr.asphalt_mat.set_shader_parameter("sky_col", hor)
	pbr.car_paint.set_shader_parameter("wetness", wet)
	pbr.car_paint.set_shader_parameter("sky_top", zen)
	pbr.car_paint.set_shader_parameter("sky_hor", hor)
	pbr.car_paint.set_shader_parameter("sky_lum", slum)
	pbr.windshield_mat.set_shader_parameter("wetness", wet)
	pbr.windshield_mat.set_shader_parameter("sky_tint", hor)
	pbr.foliage_mat.set_shader_parameter("wind_strength", wnd)
	pbr.lamp_pool_mat.albedo_color.a = lamp_on * 0.14
	pbr.lamp_head_mat.emission_energy_multiplier = 0.25 + lamp_on * 2.2
	if vol_mat:
		vol_mat.set_shader_parameter("sun_dir_world", sun.global_transform.basis.z)
		vol_mat.set_shader_parameter("ray_col", sun_c)
		vol_mat.set_shader_parameter("fog_col", hor)
		vol_mat.set_shader_parameter("fog_density", fog_d * 0.85)
		vol_mat.set_shader_parameter("ray_strength", rays)

func _apply_cycle_frame(delta: float) -> void:
	time_of_day = fposmod(time_of_day + delta * cycle_speed, 1.0)
	var ang: float = time_of_day * TAU
	var elev: float = sin(ang)
	var day_f: float = clampf(elev * 1.6, 0.0, 1.0)
	var dusk_f: float = clampf(1.0 - absf(elev) * 3.4, 0.0, 1.0)
	var night_f: float = clampf(-elev * 1.8, 0.0, 1.0)
	var pitch: float = lerpf(-8.0, -74.0, day_f) if elev >= 0.0 else -22.0
	var yaw: float = rad_to_deg(ang)
	var sun_c := Color(0.45, 0.58, 0.88).lerp(Color(1.0, 0.62, 0.30), dusk_f).lerp(Color(1.0, 0.96, 0.88), day_f)
	var zen := Color(0.02, 0.04, 0.09).lerp(Color(0.18, 0.24, 0.48), dusk_f).lerp(Color(0.14, 0.38, 0.78), day_f)
	var hor := Color(0.08, 0.12, 0.20).lerp(Color(0.95, 0.54, 0.28), dusk_f).lerp(Color(0.68, 0.80, 0.90), day_f)
	var sun_e: float = lerpf(0.24, 1.28, day_f) + dusk_f * 0.20
	current_preset = Preset.NIGHT_CITY if night_f > 0.35 else (Preset.GOLDEN_SUNSET if dusk_f > 0.35 else Preset.DAY_CLEAR)
	_apply_atmosphere(Vector3(pitch, yaw, 0.0), sun_c, sun_e, zen, hor, 0.42, night_f * 0.65, lerpf(0.0026, 0.0012, day_f), 0.14, lerpf(0.24, 1.0, day_f), 0.25, clampf(night_f + dusk_f * 0.6, 0.0, 1.0), night_f, day_f * 0.22 + dusk_f * 0.35)

func step(delta: float, qual_idx: int) -> void:
	if auto_cycle:
		_apply_cycle_frame(delta)
	var vol_on: bool = (qual_idx >= 2)
	if vol_mesh and vol_mesh.visible != vol_on:
		vol_mesh.visible = vol_on
	if vol_mat:
		vol_mat.set_shader_parameter("enabled", 1.0 if vol_on else 0.0)
	if _cam_ref and rain_pts.emitting:
		rain_pts.global_position = _cam_ref.global_position + Vector3(0, 9.0, 0)
		if not rain_pts.has_meta("base_amt"): rain_pts.set_meta("base_amt", rain_pts.amount)
		var apex_ramt: int = maxi(1, roundi(float(rain_pts.get_meta("base_amt")) * (0.45 if qual_idx == 0 else (0.75 if qual_idx == 1 else 1.0))))
		if rain_pts.amount != apex_ramt: rain_pts.amount = apex_ramt
	if current_preset == Preset.MONSOON_RAIN and not auto_cycle:
		flash_t -= delta
		if flash_t <= 0.0:
			flash_t = randf_range(5.0, 12.0)
			sun.light_energy = 2.4
			sun.light_color = Color(0.84, 0.92, 1.0)
		else:
			sun.light_energy = lerpf(sun.light_energy, 0.55, clampf(delta * 7.5, 0.0, 1.0))
			sun.light_color = sun.light_color.lerp(Color(0.62, 0.72, 0.86), clampf(delta * 6.0, 0.0, 1.0))
