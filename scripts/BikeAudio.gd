extends Node3D

const AudioRigClass = preload("res://scripts/AudioRig.gd")
var eng_low: AudioStreamPlayer3D; var eng_scream: AudioStreamPlayer3D; var chain_p: AudioStreamPlayer3D
var tire_p: AudioStreamPlayer3D; var wind_p: AudioStreamPlayer3D; var horn_p: AudioStreamPlayer3D
var tick_p: AudioStreamPlayer3D; var shift_p: AudioStreamPlayer3D; var pop_p: AudioStreamPlayer3D; var bump_p: AudioStreamPlayer3D
var _last_blink: bool = false; var _prev_gas: float = 0.0; var thumper_mode: bool = false

func _ready() -> void:
    AudioRigClass.ensure_buses()
    eng_low = _mk(_bike_wav(58.0, true), -11.0, true, "CarMuffle")
    eng_scream = _mk(_bike_wav(135.0, false), -24.0, true, "CarMuffle")
    chain_p = _mk(_tone_wav(1120.0, 1480.0, 0.18, true, 0.25), -34.0, true, "CarMuffle")
    tire_p = _mk(_noise_wav(0.28, 0.85, true), -42.0, true, "EngineExt")
    wind_p = _mk(_noise_wav(0.36, 0.28, true), -38.0, true, "EngineExt")
    shift_p = _mk(_noise_wav(0.06, 0.55, false), -10.0, false, "SFX_Mechanical")
    pop_p = _mk(_noise_wav(0.08, 0.78, false), -9.0, false, "EngineExt")
    bump_p = _mk(_tone_wav(65.0, 105.0, 0.08, false, 1.0), -11.0, false, "SFX_Mechanical")
    horn_p = _mk(_tone_wav(540.0, 560.0, 0.25, true, 1.0), -7.0, false, "SFX_Mechanical")
    tick_p = _mk(_tone_wav(1200.0, 1600.0, 0.025, false, 1.0), -15.0, false, "SFX_Mechanical")

func _mk(st: AudioStreamWAV, db: float, ap: bool, bus_nm: String) -> AudioStreamPlayer3D:
    var p := AudioStreamPlayer3D.new(); p.stream = st; p.volume_db = db; p.unit_size = 12.0; p.bus = bus_nm
    add_child(p)
    if ap: p.play()
    return p

func _bike_wav(f0: float, thump: bool) -> AudioStreamWAV:
    var sr: int = 22050; var n: int = 4410; var buf := PackedByteArray(); buf.resize(n * 2)
    for i in n:
        var t: float = float(i) / float(sr)
        var w: float = (2.0 * fmod(f0 * t, 1.0) - 1.0) * 0.52 + sin(TAU * f0 * 2.0 * t) * 0.35
        var p: float = (0.65 + 0.35 * sin(TAU * 16.0 * t)) if thump else 1.0
        buf.encode_s16(i * 2, clampi(int(tanh(w * 1.6) * p * 15000.0), -32767, 32767))
    var wav := AudioStreamWAV.new(); wav.format = AudioStreamWAV.FORMAT_16_BITS; wav.mix_rate = sr
    wav.loop_mode = AudioStreamWAV.LOOP_FORWARD; wav.loop_begin = 0; wav.loop_end = n; wav.data = buf; return wav

func _tone_wav(f1: float, f2: float, dur: float, loop_on: bool, gain: float) -> AudioStreamWAV:
    var sr: int = 22050; var n: int = int(sr * dur); var buf := PackedByteArray(); buf.resize(n * 2)
    for i in n:
        var t: float = float(i) / float(sr); var env: float = 1.0 if loop_on else exp(-t * 50.0)
        buf.encode_s16(i * 2, clampi(int((sin(TAU * f1 * t) + sin(TAU * f2 * t)) * 0.5 * env * gain * 14000.0), -32767, 32767))
    var wav := AudioStreamWAV.new(); wav.format = AudioStreamWAV.FORMAT_16_BITS; wav.mix_rate = sr
    wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop_on else AudioStreamWAV.LOOP_DISABLED; wav.loop_end = n; wav.data = buf; return wav

func _noise_wav(dur: float, lp: float, loop_on: bool) -> AudioStreamWAV:
    var sr: int = 22050; var n: int = int(sr * dur); var buf := PackedByteArray(); buf.resize(n * 2)
    var rng := RandomNumberGenerator.new(); rng.seed = 47; var prev: float = 0.0
    for i in n:
        prev = lerpf(prev, rng.randf_range(-1.0, 1.0), lp); var env: float = 1.0 if loop_on else exp(-(float(i) / float(sr)) * 36.0)
        buf.encode_s16(i * 2, clampi(int(prev * env * 13500.0), -32767, 32767))
    var wav := AudioStreamWAV.new(); wav.format = AudioStreamWAV.FORMAT_16_BITS; wav.mix_rate = sr
    wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop_on else AudioStreamWAV.LOOP_DISABLED; wav.loop_end = n; wav.data = buf; return wav

func set_cockpit_muffle(inside: bool) -> void: AudioRigClass.set_muffle_cutoff(2400.0 if inside else 18000.0)
func play_shift() -> void: shift_p.pitch_scale = randf_range(0.95, 1.15); shift_p.play()
func play_bump() -> void:
    if not bump_p.playing:
        bump_p.play()

func update_audio(rpm: float, gas: float, kmh: float, slip: float, blink_on: bool, horn_held: bool, max_rpm: float = 13500.0) -> void:
    var norm: float = clampf((rpm - 1100.0) / maxf(1500.0, max_rpm - 1100.0), 0.0, 1.0)
    eng_low.pitch_scale = lerpf(0.80, 2.30, norm); eng_low.volume_db = lerpf(-12.0, -9.0, clampf(gas * 0.5 + norm * 0.5, 0.0, 1.0))
    eng_scream.pitch_scale = lerpf(0.85, 2.85, norm)
    eng_scream.volume_db = lerpf(-38.0, -18.0 if thumper_mode else -8.0, norm)
    if _prev_gas > 0.65 and gas < 0.15 and norm > 0.45 and not pop_p.playing: pop_p.pitch_scale = randf_range(0.9, 1.3); pop_p.play()
    _prev_gas = gas
    chain_p.pitch_scale = lerpf(0.7, 1.7, clampf(kmh / 160.0, 0.0, 1.0)); chain_p.volume_db = lerpf(-44.0, -24.0, clampf(kmh / 120.0, 0.0, 1.0))
    tire_p.volume_db = lerpf(-52.0, -11.0, clampf(slip, 0.0, 1.0)); wind_p.volume_db = lerpf(-48.0, -12.0, clampf((kmh - 15.0) / 140.0, 0.0, 1.0))
    if horn_held and not horn_p.playing: horn_p.play()
    elif not horn_held and horn_p.playing: horn_p.stop()
    if blink_on != _last_blink: _last_blink = blink_on; tick_p.play()
