extends Node3D

signal lesson_finished(passed: bool, score: int, title_key: String, reward: int)

const LESSONS := [
    {"id": "8fig",    "key": "l_8fig",    "veh": "BIKE", "env": 0, "spawn": Vector3(-54, 1.1, 46),   "rot": 0.0, "reward": 120},
    {"id": "plank",   "key": "l_plank",   "veh": "BIKE", "env": 0, "spawn": Vector3(-86, 1.1, 36),   "rot": 0.0, "reward": 140},
    {"id": "apex",    "key": "l_apex",    "veh": "BIKE", "env": 0, "spawn": Vector3(-66, 1.1, -110), "rot": 0.0, "reward": 150},
    {"id": "ebrake",  "key": "l_ebrake",  "veh": "BIKE", "env": 0, "spawn": Vector3(-74, 1.1, 25),   "rot": 0.0, "reward": 140},
    {"id": "park",    "key": "l_park",    "veh": "CAR",  "env": 0, "spawn": Vector3(-31.2, 1.1, -56),"rot": 0.0, "reward": 130},
    {"id": "sbend",   "key": "l_sbend",   "veh": "CAR",  "env": 0, "spawn": Vector3(-66, 1.1, -106), "rot": 0.0, "reward": 150},
    {"id": "hill",    "key": "l_hill",    "veh": "CAR",  "env": 0, "spawn": Vector3(0, 2.8, 144),   "rot": 0.0, "reward": 140},
    {"id": "signal",  "key": "l_signal",  "veh": "CAR",  "env": 0, "spawn": Vector3(-4.8, 1.1, -36), "rot": 0.0, "reward": 160},
    {"id": "night",   "key": "l_night",   "veh": "CAR",  "env": 2, "spawn": Vector3(-4.8, 1.1, 275), "rot": 0.0, "reward": 170},
    {"id": "monsoon", "key": "l_monsoon", "veh": "CAR",  "env": 3, "spawn": Vector3(500, 1.1, 265), "rot": 0.0, "reward": 200},
]

var active_lesson: Dictionary = {}; var checkpoints: Array[Vector3] = []
var cp_idx: int = 0; var _hold_t: float = 0.0; var _marker: MeshInstance3D; var _apex_guide: Node3D; var _mat_cp: StandardMaterial3D

func _ready() -> void:
    _mat_cp = StandardMaterial3D.new(); _mat_cp.albedo_color = Color(0.15, 0.95, 0.45, 0.45)
    _mat_cp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _mat_cp.emission_enabled = true
    _mat_cp.emission = Color(0.2, 1.0, 0.5); _mat_cp.emission_energy_multiplier = 1.6
    _marker = MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 2.6; cm.bottom_radius = 2.6; cm.height = 0.35
    cm.material = _mat_cp; _marker.mesh = cm; _marker.visible = false; add_child(_marker)
    _apex_guide = Node3D.new(); _apex_guide.visible = false; add_child(_apex_guide)
    var cols := [Color(0.95, 0.2, 0.15), Color(1.0, 0.7, 0.1), Color(0.15, 0.95, 0.35), Color(0.2, 0.85, 1.0)]
    var pts := [Vector3(-66, 0.16, -95), Vector3(-61, 0.16, -84), Vector3(-60, 0.16, -72), Vector3(-66, 0.16, -58)]
    for i in 4:
        var m := StandardMaterial3D.new(); m.albedo_color = cols[i]; m.emission_enabled = true; m.emission = cols[i]; m.emission_energy_multiplier = 1.5
        var bx := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.6, 0.04, 6.0); bm.material = m
        bx.mesh = bm; bx.position = pts[i]; _apex_guide.add_child(bx)

func start_lesson(idx: int) -> Dictionary:
    active_lesson = LESSONS[idx]; cp_idx = 0; _hold_t = 0.0; checkpoints.clear()
    var lid: String = active_lesson["id"]
    if lid == "8fig": checkpoints = [Vector3(-44, 0.2, 62), Vector3(-54, 0.2, 72), Vector3(-64, 0.2, 82), Vector3(-54, 0.2, 92), Vector3(-44, 0.2, 82), Vector3(-54, 0.2, 72), Vector3(-64, 0.2, 62)]
    elif lid == "plank": checkpoints = [Vector3(-86, 0.55, 48), Vector3(-86, 0.55, 58), Vector3(-86, 0.25, 68)]
    elif lid == "apex": checkpoints = [Vector3(-66, 0.2, -95), Vector3(-60, 0.2, -72), Vector3(-66, 0.2, -55)]
    elif lid == "ebrake": checkpoints = [Vector3(-74, 0.2, 65), Vector3(-74, 0.2, 92)]
    elif lid == "park": checkpoints = [Vector3(-36, 0.2, -48)]
    elif lid == "sbend": checkpoints = [Vector3(-60.5, 0.2, -92), Vector3(-72.0, 0.2, -72), Vector3(-60.5, 0.2, -55)]
    elif lid == "hill": checkpoints = [Vector3(0, 2.8, 148), Vector3(0, 4.95, 185), Vector3(-4.5, 0.2, 248)]
    elif lid == "signal": checkpoints = [Vector3(-4.8, 0.2, -16), Vector3(-16.0, 0.2, 4.2), Vector3(-34.0, 0.2, 4.2)]
    elif lid == "night": checkpoints = [Vector3(-4.8, 0.2, 390), Vector3(-4.8, 0.2, 540), Vector3(-4.8, 0.2, 690)]
    else: checkpoints = [Vector3(520.2, 1.5, 340), Vector3(500.0, 4.7, 500), Vector3(479.8, 1.5, 660)]
    _apex_guide.visible = (lid == "apex"); _update_marker(); return active_lesson

func stop_lesson() -> void: active_lesson = {}; checkpoints.clear(); _marker.visible = false; _apex_guide.visible = false
func get_target() -> Vector3: return checkpoints[cp_idx] if (not checkpoints.is_empty() and cp_idx < checkpoints.size()) else Vector3.ZERO
func _update_marker() -> void:
    if checkpoints.is_empty() or cp_idx >= checkpoints.size(): _marker.visible = false; return
    _marker.visible = true; _marker.global_position = checkpoints[cp_idx]

func step(delta: float, veh, judge_score: int) -> String:
    if active_lesson.is_empty() or cp_idx >= checkpoints.size(): return ""
    var tgt: Vector3 = checkpoints[cp_idx]; var d: float = veh.global_position.distance_to(tgt); var lid: String = active_lesson["id"]
    if lid == "park" or (lid == "ebrake" and cp_idx == 1):
        var ok: bool = d < (2.4 if lid == "park" else 4.5) and veh.speed_kmh < 2.5
        if lid == "park": ok = ok and absf(veh.global_transform.basis.z.z) > 0.90
        if ok:
            _hold_t += delta
            if _hold_t >= 1.0: _finish(judge_score); return ""
            return "HOLD STEADY... %.1fs" % (1.0 - _hold_t)
        _hold_t = 0.0; return ""
    if lid == "hill" and cp_idx == 0:
        if d < 4.5 and veh.speed_kmh < 2.0:
            _hold_t += delta
            if _hold_t >= 0.8: cp_idx += 1; _hold_t = 0.0; _update_marker(); return "HILL HOLD OK! CLIMB NOW"
            return "HOLD ON SLOPE..."
        return ""
    if d < (2.8 if lid == "plank" else 6.0):
        cp_idx += 1; _update_marker()
        if cp_idx >= checkpoints.size(): _finish(judge_score)
        else: return "CHECKPOINT %d/%d" % [cp_idx, checkpoints.size()]
    return ""

func _finish(judge_score: int) -> void:
    var passed: bool = judge_score >= 70; var rw: int = int(active_lesson.get("reward", 100)) if passed else 20
    var tk: String = active_lesson.get("key", "l_8fig"); stop_lesson(); lesson_finished.emit(passed, judge_score, tk, rw)
