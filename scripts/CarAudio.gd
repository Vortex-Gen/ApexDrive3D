extends Node3D

var eng_player: AudioStreamPlayer3D
var horn_player: AudioStreamPlayer3D
var tick_player: AudioStreamPlayer3D
var _last_blink: bool = false

func _ready() -> void:
    eng_player = AudioStreamPlayer3D.new()
    eng_player.stream = _make_engine_wav()
    eng_player.volume_db = -12.0
    eng_player.unit_size = 12.0
    add_child(eng_player)
    eng_player.play()

    horn_player = AudioStreamPlayer3D.new()
    horn_player.stream = _make_tone_wav(415.0, 520.0, 0.35, true)
    horn_player.volume_db = -6.0
    add_child(horn_player)

    tick_player = AudioStreamPlayer3D.new()
    tick_player.stream = _make_tone_wav(950.0, 1400.0, 0.035, false)
    tick_player.volume_db = -14.0
    add_child(tick_player)

func _make_engine_wav() -> AudioStreamWAV:
    var sr: int = 22050
    var n: int = 4410
    var buf := PackedByteArray()
    buf.resize(n * 2)
    var base_f: float = 55.0
    for i in n:
        var t: float = float(i) / float(sr)
        var w: float = sin(TAU * base_f * t) * 0.45 + sin(TAU * base_f * 2.0 * t) * 0.32 + sin(TAU * base_f * 3.0 * t) * 0.16
        var s: int = clampi(int(tanh(w * 1.4) * 16000.0), -32767, 32767)
        buf.encode_s16(i * 2, s)
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = sr
    wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
    wav.loop_begin = 0
    wav.loop_end = n
    wav.data = buf
    return wav

func _make_tone_wav(f1: float, f2: float, dur: float, loop_on: bool) -> AudioStreamWAV:
    var sr: int = 22050
    var n: int = int(sr * dur)
    var buf := PackedByteArray()
    buf.resize(n * 2)
    for i in n:
        var t: float = float(i) / float(sr)
        var env: float = 1.0 if loop_on else exp(-t * 55.0)
        var w: float = (sin(TAU * f1 * t) + sin(TAU * f2 * t)) * 0.5 * env
        buf.encode_s16(i * 2, clampi(int(w * 14000.0), -32767, 32767))
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = sr
    wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop_on else AudioStreamWAV.LOOP_DISABLED
    wav.loop_end = n
    wav.data = buf
    return wav

func update_audio(rpm: float, gas: float, blink_on: bool, horn_held: bool) -> void:
    var norm: float = clampf((rpm - 850.0) / 6350.0, 0.0, 1.0)
    eng_player.pitch_scale = lerpf(0.75, 2.55, norm)
    eng_player.volume_db = lerpf(-15.0, -7.0, clampf(norm * 0.6 + gas * 0.4, 0.0, 1.0))
    if horn_held and not horn_player.playing:
        horn_player.play()
    elif not horn_held and horn_player.playing:
        horn_player.stop()
    if blink_on != _last_blink:
        _last_blink = blink_on
        tick_player.play()
