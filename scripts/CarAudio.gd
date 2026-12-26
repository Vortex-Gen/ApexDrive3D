extends Node3D

var eng_p: AudioStreamPlayer3D
var turbo_p: AudioStreamPlayer3D
var tire_p: AudioStreamPlayer3D
var wind_p: AudioStreamPlayer3D
var horn_p: AudioStreamPlayer3D
var tick_p: AudioStreamPlayer3D
var shift_p: AudioStreamPlayer3D
var _last_blink: bool = false

func _ready() -> void:
    eng_p = _mk(_engine_wav(), -12.0, true)
    turbo_p = _mk(_tone_wav(1650.0, 2100.0, 0.22, true, 0.3), -26.0, true)
    tire_p = _mk(_noise_wav(0.32, 0.88, true), -28.0, true)
    wind_p = _mk(_noise_wav(0.40, 0.22, true), -28.0, true)
    horn_p = _mk(_tone_wav(415.0, 520.0, 0.35, true, 1.0), -6.0, false)
    tick_p = _mk(_tone_wav(980.0, 1420.0, 0.032, false, 1.0), -14.0, false)
    shift_p = _mk(_noise_wav(0.08, 0.45, false), -11.0, false)

func _mk(st: AudioStreamWAV, db: float, auto_play: bool) -> AudioStreamPlayer3D:
    var p := AudioStreamPlayer3D.new()
    p.stream = st; p.volume_db = db; p.unit_size = 12.0
    add_child(p)
    if auto_play: p.play()
    return p

func _engine_wav() -> AudioStreamWAV:
    var sr: int = 22050; var n: int = 4410; var buf := PackedByteArray(); buf.resize(n * 2)
    for i in n:
        var t: float = float(i) / float(sr)
        var w: float = sin(TAU * 55.0 * t) * 0.45 + sin(TAU * 110.0 * t) * 0.30 + sin(TAU * 165.0 * t) * 0.18 + sin(TAU * 220.0 * t) * 0.08
        buf.encode_s16(i * 2, clampi(int(tanh(w * 1.4) * 15500.0), -32767, 32767))
    return _wrap_wav(buf, sr, n, true)

func _tone_wav(f1: float, f2: float, dur: float, loop_on: bool, gain: float) -> AudioStreamWAV:
    var sr: int = 22050; var n: int = int(sr * dur); var buf := PackedByteArray(); buf.resize(n * 2)
    for i in n:
        var t: float = float(i) / float(sr)
        var env: float = 1.0 if loop_on else exp(-t * 58.0)
        var w: float = (sin(TAU * f1 * t) + sin(TAU * f2 * t)) * 0.5 * env * gain
        buf.encode_s16(i * 2, clampi(int(w * 14000.0), -32767, 32767))
    return _wrap_wav(buf, sr, n, loop_on)

func _noise_wav(dur: float, lp: float, loop_on: bool) -> AudioStreamWAV:
    var sr: int = 22050; var n: int = int(sr * dur); var buf := PackedByteArray(); buf.resize(n * 2)
    var rng := RandomNumberGenerator.new(); rng.seed = 91; var prev: float = 0.0
    for i in n:
        var nz: float = rng.randf_range(-1.0, 1.0)
        prev = lerpf(prev, nz, lp)
        var env: float = 1.0 if loop_on else exp(-(float(i) / float(sr)) * 34.0)
        var chirp: float = 0.65 + 0.35 * sin(TAU * 18.0 * (float(i) / float(sr))) if loop_on else 1.0
        buf.encode_s16(i * 2, clampi(int(prev * env * chirp * 13500.0), -32767, 32767))
    return _wrap_wav(buf, sr, n, loop_on)

func _wrap_wav(buf: PackedByteArray, sr: int, n: int, loop_on: bool) -> AudioStreamWAV:
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS; wav.mix_rate = sr
    wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop_on else AudioStreamWAV.LOOP_DISABLED
    wav.loop_begin = 0; wav.loop_end = n; wav.data = buf; return wav

func play_shift() -> void:
    shift_p.pitch_scale = randf_range(0.92, 1.12); shift_p.play()

func update_audio(rpm: float, gas: float, kmh: float, slip: float, blink_on: bool, horn_held: bool) -> void:
    var norm: float = clampf((rpm - 850.0) / 6350.0, 0.0, 1.0)
    eng_p.pitch_scale = lerpf(0.74, 2.60, norm)
    eng_p.volume_db = lerpf(-15.0, -7.0, clampf(norm * 0.65 + gas * 0.35, 0.0, 1.0))
    turbo_p.pitch_scale = lerpf(0.7, 1.45, norm)
    turbo_p.volume_db = lerpf(-38.0, -21.0, clampf(norm * gas, 0.0, 1.0))
    tire_p.pitch_scale = lerpf(0.88, 1.25, clampf(slip, 0.0, 1.0))
    tire_p.volume_db = lerpf(-48.0, -10.0, clampf(slip, 0.0, 1.0))
    var spd_n: float = clampf((kmh - 20.0) / 140.0, 0.0, 1.0)
    wind_p.volume_db = lerpf(-46.0, -14.0, spd_n)
    if horn_held and not horn_p.playing: horn_p.play()
    elif not horn_held and horn_p.playing: horn_p.stop()
    if blink_on != _last_blink:
        _last_blink = blink_on; tick_p.play()
