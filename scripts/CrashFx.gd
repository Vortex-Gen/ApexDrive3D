extends Node3D
var prev := Vector3.ZERO; var shake: float = 0.0; var damage: float = 0.0; var last
var sparks: CPUParticles3D; var debris: CPUParticles3D; var smoke: CPUParticles3D; var snd: AudioStreamPlayer3D

func _ready() -> void:
    sparks = _fx(60, 0.5, Color(1.0, 0.7, 0.2), 0.05, 9.0, -9.8, true)
    debris = _fx(24, 1.2, Color(0.12, 0.12, 0.13), 0.14, 6.0, -9.8, true)
    smoke = _fx(30, 2.0, Color(0.35, 0.35, 0.36, 0.45), 0.45, 1.0, 1.4, false)
    snd = AudioStreamPlayer3D.new(); snd.stream = _crash_wav(); snd.unit_size = 14.0; add_child(snd)

func _fx(n: int, life: float, col: Color, size: float, vel: float, grav: float, burst: bool) -> CPUParticles3D:
    var p := CPUParticles3D.new(); p.amount = n; p.lifetime = life; p.one_shot = burst; p.explosiveness = 0.95 if burst else 0.0
    var m := StandardMaterial3D.new(); m.albedo_color = col; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    var b := BoxMesh.new(); b.size = Vector3.ONE * size; b.material = m; p.mesh = b
    p.direction = Vector3.UP; p.spread = 70.0 if burst else 15.0; p.initial_velocity_min = vel * 0.4; p.initial_velocity_max = vel
    p.gravity = Vector3(0, grav, 0); p.local_coords = false; p.emitting = false; add_child(p); return p

func _crash_wav() -> AudioStreamWAV:
    var data := PackedByteArray(); data.resize(22050 * 2)
    for i in 22050:
        var t: float = i / 22050.0
        var s: float = randf_range(-1, 1) * exp(-t * 9.0) * 0.6 + sin(TAU * 55.0 * t) * exp(-t * 7.0) * 0.5
        if t > 0.12: s += sin(TAU * 3100.0 * t) * randf() * exp(-(t - 0.12) * 8.0) * 0.18
        data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000))
    var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 22050; w.data = data; return w

func step(veh, cam: Camera3D, delta: float) -> void:
    if veh != last: last = veh; prev = veh.linear_velocity; veh.contact_monitor = true; veh.max_contacts_reported = 4
    var hit: float = (veh.linear_velocity - prev).length(); prev = veh.linear_velocity
    if hit > 2.5 and veh.get_contact_count() > 0:
        var k: float = clampf(hit / 12.0, 0.2, 1.0)
        shake = k; damage = minf(100.0, damage + k * 45.0)
        var at: Vector3 = veh.to_global(Vector3(0, 0.6, 2.0))
        sparks.global_position = at; debris.global_position = at; sparks.restart(); debris.restart()
        snd.global_position = at; snd.volume_db = lerpf(-10.0, 4.0, k); snd.pitch_scale = randf_range(0.85, 1.15); snd.play()
        Input.vibrate_handheld(int(250 * k))
    smoke.global_position = veh.to_global(Vector3(0, 0.95, 1.7)); smoke.emitting = damage > 45.0
    damage = maxf(0.0, damage - delta * 3.0); shake = move_toward(shake, 0.0, delta * 2.0)
    cam.h_offset = randf_range(-1, 1) * shake * 0.18; cam.v_offset = randf_range(-1, 1) * shake * 0.14
