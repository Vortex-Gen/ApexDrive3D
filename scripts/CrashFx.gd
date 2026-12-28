extends Node3D
var prev := Vector3.ZERO; var shake: float = 0.0; var damage: float = 0.0; var last; var shake_off := Vector2.ZERO
var sparks: CPUParticles3D; var debris: CPUParticles3D; var smoke: CPUParticles3D; var snd: AudioStreamPlayer3D; var _cd: float = 0.0

func _ready() -> void:
    sparks = _fx(36, 0.45, Color(1.0, 0.72, 0.22), 0.045, 9.0, -9.8, true)
    debris = _fx(14, 1.0, Color(0.12, 0.12, 0.13), 0.12, 6.0, -9.8, true)
    smoke = _fx(18, 1.8, Color(0.32, 0.34, 0.36, 0.32), 0.28, 1.0, 1.5, false)
    snd = AudioStreamPlayer3D.new(); snd.stream = _crash_wav(); snd.unit_size = 14.0; add_child(snd)

func _fx(n: int, life: float, col: Color, size: float, vel: float, grav: float, burst: bool) -> CPUParticles3D:
    var p := CPUParticles3D.new(); p.amount = n; p.lifetime = life; p.one_shot = burst; p.explosiveness = 0.95 if burst else 0.0
    var m := StandardMaterial3D.new(); m.albedo_color = col; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    var b := BoxMesh.new(); b.size = Vector3.ONE * size; b.material = m; p.mesh = b
    p.direction = Vector3.UP; p.spread = 70.0 if burst else 18.0; p.initial_velocity_min = vel * 0.4; p.initial_velocity_max = vel
    p.gravity = Vector3(0, grav, 0); p.local_coords = false; p.emitting = false; add_child(p); return p

func _crash_wav() -> AudioStreamWAV:
    var data := PackedByteArray(); data.resize(22050 * 2)
    for i in 22050:
        var t: float = i / 22050.0
        var s: float = randf_range(-1, 1) * exp(-t * 9.0) * 0.6 + sin(TAU * 55.0 * t) * exp(-t * 7.0) * 0.5
        if t > 0.12: s += sin(TAU * 3100.0 * t) * randf() * exp(-(t - 0.12) * 8.0) * 0.18
        data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000))
    var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 22050; w.data = data; return w

func step(veh, _cam: Camera3D, delta: float) -> void:
    if veh != last: last = veh; prev = veh.linear_velocity; _cd = 0.5; veh.contact_monitor = true; veh.max_contacts_reported = 4
    var hit: float = (veh.linear_velocity - prev).length(); prev = veh.linear_velocity
    if _cd > 0.0: _cd -= delta
    if _cd <= 0.0 and hit > 6.5 and hit < 55.0 and veh.get_contact_count() > 0:
        _cd = 0.45
        var k: float = clampf(hit / 18.0, 0.2, 1.0)
        shake = k; damage = minf(100.0, damage + k * 40.0)
        var at: Vector3 = veh.to_global(Vector3(0, 0.6, 2.0))
        sparks.global_position = at; debris.global_position = at; sparks.restart(); debris.restart()
        snd.global_position = at; snd.volume_db = lerpf(-10.0, 3.0, k); snd.pitch_scale = randf_range(0.85, 1.15); snd.play()
        Input.vibrate_handheld(int(180 * k))
    var sm: float = 0.22 if ("cam_mode" in veh and veh.cam_mode != 0) else 1.0
    smoke.global_position = veh.to_global(Vector3(0, 0.92, 1.65)); smoke.emitting = damage > 45.0 and sm >= 1.0
    damage = maxf(0.0, damage - delta * 3.2); shake = move_toward(shake, 0.0, delta * 2.2)
    shake_off = Vector2(randf_range(-1, 1) * shake * 0.14 * sm, randf_range(-1, 1) * shake * 0.10 * sm)
