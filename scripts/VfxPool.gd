extends Node3D

var sparks: CPUParticles3D
var debris: CPUParticles3D
var dust_l: CPUParticles3D
var dust_r: CPUParticles3D

func _ready() -> void:
	sparks = _mk_burst(18, 0.35, 6.0, 13.0, -14.0, Color(1.0, 0.72, 0.18, 1.0), 0.035, true)
	debris = _mk_burst(12, 0.65, 3.0, 8.0, -18.0, Color(0.22, 0.22, 0.24, 0.95), 0.075, false)
	dust_l = _mk_dust(); dust_r = _mk_dust()

func _mk_burst(amt: int, life: float, vmin: float, vmax: float, grav_y: float, col: Color, rad: float, glow: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.amount = amt; p.lifetime = life; p.one_shot = true; p.explosiveness = 0.92; p.emitting = false
	var m := BoxMesh.new(); m.size = Vector3(rad, rad, rad * 2.2)
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo = true
	if glow: mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.material = mat; p.mesh = m; p.direction = Vector3(0, 0.6, 0); p.spread = 110.0
	p.initial_velocity_min = vmin; p.initial_velocity_max = vmax; p.gravity = Vector3(0, grav_y, 0)
	var g := Gradient.new(); g.set_color(0, col); g.set_color(1, Color(col.r, col.g, col.b, 0.0)); p.color_ramp = g
	add_child(p); return p

func _mk_dust() -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.amount = 14; p.lifetime = 0.75; p.local_coords = false; p.emitting = false
	var sm := SphereMesh.new(); sm.radius = 0.24; sm.height = 0.44; sm.radial_segments = 6; sm.rings = 3
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.vertex_color_use_as_albedo = true
	sm.material = mat; p.mesh = sm; p.direction = Vector3(0, 0.4, -1); p.spread = 28.0
	p.initial_velocity_min = 0.8; p.initial_velocity_max = 2.2; p.gravity = Vector3(0, 0.6, 0)
	p.scale_amount_min = 0.6; p.scale_amount_max = 1.9
	var g := Gradient.new(); g.set_color(0, Color(0.56, 0.50, 0.42, 0.34)); g.set_color(1, Color(0.56, 0.50, 0.42, 0.0)); p.color_ramp = g
	add_child(p); return p

func spawn_impact(pos: Vector3, strength: float) -> void:
	sparks.global_position = pos; debris.global_position = pos
	var apex_ar: float = clampf(strength, 0.25, 1.0)
	if not sparks.has_meta("base_amt"): sparks.set_meta("base_amt", sparks.amount)
	if not debris.has_meta("base_amt"): debris.set_meta("base_amt", debris.amount)
	var apex_samt: int = maxi(1, roundi(float(sparks.get_meta("base_amt")) * apex_ar))
	var apex_damt: int = maxi(1, roundi(float(debris.get_meta("base_amt")) * apex_ar))
	if sparks.amount != apex_samt: sparks.amount = apex_samt
	if debris.amount != apex_damt: debris.amount = apex_damt
	sparks.restart(); debris.restart()

func step_vfx(veh, is_bike: bool, grip: float, kmh: float, qual_idx: int) -> void:
	var offroad: bool = grip < 0.72
	var emit_on: bool = qual_idx > 0 and ((offroad and kmh > 14.0) or (veh.slip_amount > 0.42 and kmh > 18.0))
	if is_bike:
		dust_l.global_position = veh.to_global(Vector3(0, 0.14, -0.78))
		dust_l.emitting = emit_on; dust_r.emitting = false
	else:
		dust_l.global_position = veh.to_global(Vector3(0.90, 0.14, -1.36))
		dust_r.global_position = veh.to_global(Vector3(-0.90, 0.14, -1.36))
		dust_l.emitting = emit_on; dust_r.emitting = emit_on
