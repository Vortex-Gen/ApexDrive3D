extends RefCounted

static var _init_done: bool = false
static var _muffle_lpf: AudioEffectLowPassFilter

static func ensure_buses() -> void:
    if _init_done: return
    _init_done = true
    _add_bus("EngineExt", "Master")
    var m_idx: int = _add_bus("CarMuffle", "EngineExt")
    _muffle_lpf = AudioEffectLowPassFilter.new()
    _muffle_lpf.cutoff_hz = 18000.0
    AudioServer.add_bus_effect(m_idx, _muffle_lpf)
    _add_bus("SFX_Mechanical", "Master")
    _add_bus("AmbientWorld", "Master")
    _add_bus("UI_Voice", "Master")

static func _add_bus(nm: String, send_to: String) -> int:
    var idx: int = AudioServer.get_bus_index(nm)
    if idx == -1:
        idx = AudioServer.bus_count
        AudioServer.add_bus(idx)
        AudioServer.set_bus_name(idx, nm)
        AudioServer.set_bus_send(idx, send_to)
    return idx

static func set_muffle_cutoff(hz: float) -> void:
    ensure_buses()
    if _muffle_lpf: _muffle_lpf.cutoff_hz = hz

static func duck_engine(active: bool) -> void:
    ensure_buses()
    var idx: int = AudioServer.get_bus_index("EngineExt")
    if idx != -1: AudioServer.set_bus_volume_db(idx, -6.0 if active else 0.0)
