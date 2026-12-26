extends Node

enum Preset { DAY_CLEAR, GOLDEN_SUNSET, NIGHT_CITY, MONSOON_RAIN, DENSE_FOG }
const NAMES := ["DAY CLEAR", "SUNSET", "NIGHT CITY", "MONSOON", "DENSE FOG"]

var current_preset: int = Preset.DAY_CLEAR
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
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
    _build_rain_pool()
    apply_preset(Preset.DAY_CLEAR)

func _build_rain_pool() -> void:
    rain_pts = CPUParticles3D.new()
    rain_pts.amount = 140
    rain_pts.lifetime = 0.65
    rain_pts.emitting = false
    rain_pts.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    rain_pts.emission_box_extents = Vector3(14.0, 0.5, 18.0)
    rain_pts.direction = Vector3(-0.15, -1.0, -0.25)
    rain_pts.spread = 4.0
    rain_pts.initial_velocity_min = 18.0
    rain_pts.initial_velocity_max = 24.0
    var bm := BoxMesh.new()
    bm.size = Vector3(0.025, 0.75, 0.025)
    var rm := StandardMaterial3D.new()
    rm.albedo_color = Color(0.75, 0.85, 0.96, 0.36)
    rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    bm.material = rm
    rain_pts.mesh = bm
    add_child(rain_pts)

func cycle_preset() -> String:
    apply_preset((current_preset + 1) % NAMES.size())
    return NAMES[current_preset]

func apply_preset(idx: int) -> void:
    current_preset = idx
    var presets := {
        Preset.DAY_CLEAR:     [Vector3(-42, 36, 0), Color(1.0, 0.96, 0.88), 1.28, Color(0.14, 0.38, 0.78), Color(0.68, 0.80, 0.90), 0.42, 0.10, 0.0012, 0.12, 1.0, 0.18, 0.0],
        Preset.GOLDEN_SUNSET: [Vector3(-11, 52, 0), Color(1.0, 0.62, 0.30), 1.05, Color(0.18, 0.24, 0.48), Color(0.95, 0.54, 0.28), 0.52, 0.25, 0.0020, 0.18, 0.75, 0.45, 0.75],
        Preset.NIGHT_CITY:    [Vector3(-25, -40, 0), Color(0.45, 0.58, 0.88), 0.24, Color(0.02, 0.04, 0.09), Color(0.08, 0.12, 0.20), 0.35, 0.75, 0.0028, 0.25, 0.22, 0.35, 1.0],
        Preset.MONSOON_RAIN:  [Vector3(-36, 24, 0), Color(0.74, 0.80, 0.88), 0.62, Color(0.24, 0.30, 0.38), Color(0.44, 0.50, 0.56), 0.92, 0.82, 0.0045, 0.92, 0.52, 0.75, 0.85],
        Preset.DENSE_FOG:     [Vector3(-30, 40, 0), Color(0.86, 0.88, 0.90), 0.75, Color(0.54, 0.58, 0.62), Color(0.74, 0.76, 0.78), 0.85, 0.35, 0.0145, 0.40, 0.65, 0.25, 0.55],
    }
    var cfg: Array = presets[idx]
    sun.rotation_degrees = cfg[0]
    sun.light_color = cfg[1]
    sun.light_energy = cfg[2]
    sky_mat.set_shader_parameter("zenith_col", cfg[3])
    sky_mat.set_shader_parameter("horizon_col", cfg[4])
    sky_mat.set_shader_parameter("sun_tint", cfg[1])
    sky_mat.set_shader_parameter("cloud_cover", cfg[5])
    sky_mat.set_shader_parameter("cloud_darkness", cfg[6])
    env.fog_light_color = cfg[4]
    env.fog_density = cfg[7]
    env.ambient_light_energy = 0.52 if idx == Preset.NIGHT_CITY else 1.12
    pbr.asphalt_mat.set_shader_parameter("wetness", cfg[8])
    pbr.asphalt_mat.set_shader_parameter("sky_col", cfg[4])
    pbr.car_paint.set_shader_parameter("wetness", cfg[8])
    pbr.car_paint.set_shader_parameter("sky_top", cfg[3])
    pbr.car_paint.set_shader_parameter("sky_hor", cfg[4])
    pbr.car_paint.set_shader_parameter("sky_lum", cfg[9])
    pbr.windshield_mat.set_shader_parameter("wetness", cfg[8])
    pbr.windshield_mat.set_shader_parameter("sky_tint", cfg[4])
    pbr.foliage_mat.set_shader_parameter("wind_strength", cfg[10])
    var lamp_on: float = cfg[11]
    pbr.lamp_pool_mat.albedo_color.a = lamp_on * 0.14
    pbr.lamp_head_mat.emission_energy_multiplier = 0.25 + lamp_on * 2.2
    rain_pts.emitting = (idx == Preset.MONSOON_RAIN)

func step(delta: float, qual_idx: int) -> void:
    if _cam_ref and rain_pts.emitting:
        rain_pts.global_position = _cam_ref.global_position + Vector3(0, 9.0, 0)
        rain_pts.amount_ratio = 0.45 if qual_idx == 0 else (0.75 if qual_idx == 1 else 1.0)
    if current_preset == Preset.MONSOON_RAIN:
        flash_t -= delta
        if flash_t <= 0.0:
            flash_t = randf_range(6.0, 14.0)
            sun.light_energy = 2.6
        else:
            sun.light_energy = lerpf(sun.light_energy, 0.62, clampf(delta * 8.0, 0.0, 1.0))
