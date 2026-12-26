extends RefCounted

signal infraction(cue_id: String, delta: int)

var score: int = 100
var log_items: Array = []
var _cds: Dictionary = {}
var _prev_kmh: float = 0.0
var _turn_hold: float = 0.0

func reset() -> void:
    score = 100; log_items.clear(); _cds.clear(); _prev_kmh = 0.0; _turn_hold = 0.0

func record_violation(cue_id: String, pts: int) -> void:
    if _cds.get(cue_id, 0.0) > 0.0: return
    _cds[cue_id] = 4.5
    score = maxi(0, score - pts)
    log_items.append({"cue": cue_id, "pts": pts})
    infraction.emit(cue_id, pts)

func step(delta: float, veh, steer_in: float, biome: String, env_preset: int, traffic_cars: Array) -> void:
    for k: String in _cds.keys():
        _cds[k] = maxf(0.0, float(_cds[k]) - delta)
    var kmh: float = veh.speed_kmh
    # 1. Impact / Crash detection
    if (_prev_kmh - kmh) > 15.0 and _prev_kmh > 22.0:
        record_violation("crash", 12)
    _prev_kmh = kmh
    # 2. Speed Limit check by Biome
    var lim: float = 48.0 if biome == "ACADEMY HUB" else (65.0 if biome == "METRO CITY" else (88.0 if biome == "EXPRESS HIGHWAY" else 55.0))
    if kmh > lim:
        record_violation("overspeed", 10)
    # 3. Missing Indicator on sustained turn
    if kmh > 14.0 and absf(steer_in) > 0.45 and not veh.ind_left and not veh.ind_right and not veh.hazard_on:
        _turn_hold += delta
        if _turn_hold > 0.85:
            _turn_hold = 0.0; record_violation("no_ind", 10)
    else:
        _turn_hold = maxf(0.0, _turn_hold - delta * 2.0)
    # 4. Dense Fog without Hazard Lights
    if env_preset == 4 and kmh > 15.0 and not veh.hazard_on:
        record_violation("fog_haz", 8)
    # 5. Night/Sunset High Beam blinding oncoming AI traffic
    if env_preset in [1, 2] and veh.light_mode == 2:
        var fwd: Vector3 = veh.global_transform.basis.z
        for c in traffic_cars:
            var n: Node3D = c["node"]
            if not n.visible: continue
            var to_ai: Vector3 = n.global_position - veh.global_position
            var d: float = to_ai.length()
            if d < 36.0 and to_ai.dot(fwd) > 6.0 and n.global_transform.basis.z.dot(fwd) < -0.5:
                record_violation("high_beam", 10); break
