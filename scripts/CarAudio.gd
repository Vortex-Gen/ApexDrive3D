extends Node3D

const AudioRigClass = preload("res://scripts/AudioRig.gd")
var eng_low: AudioStreamPlayer3D; var eng_hi: AudioStreamPlayer3D; var turbo_p: AudioStreamPlayer3D
var tire_p: AudioStreamPlayer3D; var wind_p: AudioStreamPlayer3D; var horn_p: AudioStreamPlayer3D
var tick_p: AudioStreamPlayer3D; var shift_p: AudioStreamPlayer3D; var pop_p: AudioStreamPlayer3D; var bump_p: AudioStreamPlayer3D
var _last_blink: bool = false; var _prev_gas: float = 0.0

func _ready() -> void:
    AudioRigClass.ensure_buses()
    eng_low = _mk(_combustion_wav(44.0, true), -11.0, true, "CarMuffle")
    eng_hi = _mk(_combustion_wav(88.0, false), -20.0, true, "CarMuffle")
    turbo_p = _mk(_tone_wav(1700.0, 2180.0, 0.20, true, 0.3), -34.0, true, "CarMuffle")
    tire_p = _mk(_noise_wav(0.32, 0.88, true), -38.0, true, "EngineExt")
    wind_p = _mk(_noise_wav(0.40, 0.20, true), -38.0, true, "CarMuffle")
    shift_p = _mk(_noise_wav(0.08, 0.42, false), -10.0, false, "SFX_Mechanical")
    pop_p = _mk(_noise_wav(0.10, 0.72, false), -9.0, false, "EngineExt")
    bump_p = _mk(_tone_wav(48.0, 78.0, 0.11, false, 1.0), -9.0, false, "SFX_Mechanical")
    horn_p = _mk(_tone_wav(410.0, 515.0, 0.35, true, 1.0), -6.0, false, "SFX_Mechanical")
    tick_p = _mk(_tone_wav(1050.0, 1520.0, 0.028, false, 1.0), -14.0, false, "SFX_Mechanical")

func _mk(st: AudioStreamWAV, db: float, auto_play: bool, bus_nm: String) -> AudioStreamPlayer3D:
    var p := AudioStreamPlayer3D.new(); p.stream = st; p.volume_db = db; p.unit_size = 14.0; p.bus = bus_nm
    add_child(p)
    if auto_play: p.play()
    return p

func _combustion_wav(f0: float, lope: bool) -> AudioStreamWAV:
    var sr: int = 22050; var n: int = 4410; var buf := PackedByteArray(); buf.resize(n * 2)
    for i in n:
        var t: float = float(i) / float(sr)
        var saw: float = (2.0 * fmod(f0 * t, 1.0) - 1.0) * 0.48
        var sub: float = sin(TAU * f0 * 0.5 * t) * 0.42 + sin(TAU * f0 * 2.0 * t) * 0.25
        var pulse: float = (0.78 + 0.22 * sin(TAU * 12.0 * t)) if lope else 1.0
        buf.encode_s16(i * 2, clampi(int(tanh((saw + sub) * 1.45) * pulse * 15500.0), -32767, 32767))
    return _wrap_wav(buf, sr, n, true)

func _tone_wav(f1: float, f2: float, dur: float, loop_on: bool, gain: float) -> AudioStreamWAV:
    var sr: int = 22050; var n: int = int(sr * dur); var buf := PackedByteArray(); buf.resize(n * 2)
    for i in n:
        var t: float = float(i) / float(sr); var env: float = 1.0 if loop_on else exp(-t * 48.0)
        buf.encode_s16(i * 2, clampi(int((sin(TAU * f1 * t) + sin(TAU * f2 * t)) * 0.5 * env * gain * 14000.0), -32767, 32767))
    return _wrap_wav(buf, sr, n, loop_on)

func _noise_wav(dur: float, lp: float, loop_on: bool) -> AudioStreamWAV:
    var sr: int = 22050; var n: int = int(sr * dur); var buf := PackedByteArray(); buf.resize(n * 2)
    var rng := RandomNumberGenerator.new(); rng.seed = 91; var prev: float = 0.0
    for i in n:
        prev = lerpf(prev, rng.randf_range(-1.0, 1.0), lp)
        var env: float = 1.0 if loop_on else exp(-(float(i) / float(sr)) * 34.0)
        var chirp: float = 0.65 + 0.35 * sin(TAU * 18.0 * (float(i) / float(sr))) if loop_on else 1.0
        buf.encode_s16(i * 2, clampi(int(prev * env * chirp * 13500.0), -32767, 32767))
    return _wrap_wav(buf, sr, n, loop_on)

func _wrap_wav(buf: PackedByteArray, sr: int, n: int, loop_on: bool) -> AudioStreamWAV:
    var wav := AudioStreamWAV.new(); wav.format = AudioStreamWAV.FORMAT_16_BITS; wav.mix_rate = sr
    wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop_on else AudioStreamWAV.LOOP_DISABLED
    wav.loop_begin = 0; wav.loop_end = n; wav.data = buf; return wav

func set_cockpit_muffle(inside: bool) -> void: AudioRigClass.set_muffle_cutoff(780.0 if inside else 18000.0)
func play_shift() -> void: shift_p.pitch_scale = randf_range(0.92, 1.12); shift_p.play()
func play_bump() -> void:
    if not bump_p.playing:
        bump_p.pitch_scale = randf_range(0.85, 1.15)
        bump_p.play()

var _real_done := false
func _use_real_engine() -> void:
    _real_done = true
    if not ResourceLoader.exists("res://assets/audio/engine.wav"): return
    var w: AudioStreamWAV = load("res://assets/audio/engine.wav").duplicate()
    w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = int(w.get_length() * w.mix_rate)
    eng_low.stream = w; eng_low.play()

func update_audio(rpm: float, gas: float, kmh: float, slip: float, blink_on: bool, horn_held: bool, max_rpm: float = 7200.0) -> void:
    if not _real_done: _use_real_engine()
    var norm: float = clampf((rpm - 850.0) / maxf(1000.0, max_rpm - 850.0), 0.0, 1.0)
    eng_low.pitch_scale = lerpf(0.75, 2.25, norm); eng_low.volume_db = lerpf(-13.0, -9.0, clampf(gas * 0.5 + norm * 0.5, 0.0, 1.0))
    eng_hi.pitch_scale = lerpf(0.70, 2.35, norm); eng_hi.volume_db = lerpf(-34.0, -8.0, norm)
    if _prev_gas > 0.65 and gas < 0.15 and norm > 0.48 and not pop_p.playing: pop_p.pitch_scale = randf_range(0.85, 1.25); pop_p.play()
    _prev_gas = gas
    turbo_p.pitch_scale = lerpf(0.7, 1.5, norm); turbo_p.volume_db = lerpf(-42.0, -21.0, clampf(norm * gas, 0.0, 1.0))
    tire_p.pitch_scale = lerpf(0.88, 1.28, clampf(slip, 0.0, 1.0)); tire_p.volume_db = lerpf(-50.0, -9.0, clampf(slip, 0.0, 1.0))
    wind_p.volume_db = lerpf(-48.0, -14.0, clampf((kmh - 20.0) / 140.0, 0.0, 1.0))
    if horn_held and not horn_p.playing: horn_p.play()
    elif not horn_held and horn_p.playing: horn_p.stop()
    if blink_on != _last_blink: _last_blink = blink_on; tick_p.play()
