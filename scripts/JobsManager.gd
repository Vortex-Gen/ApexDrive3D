extends Node3D

signal job_finished(title: String, coins: int, xp: int)

var active_job: String = ""
var stage: int = 0
var pts: Array[Vector3] = []
var timer_t: float = 0.0
var _hold_t: float = 0.0
var _marker: MeshInstance3D
var _mat: StandardMaterial3D

func _ready() -> void:
    _mat = StandardMaterial3D.new(); _mat.albedo_color = Color(1.0, 0.78, 0.12, 0.50)
    _mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _mat.emission_enabled = true
    _mat.emission = Color(1.0, 0.75, 0.10); _mat.emission_energy_multiplier = 1.8
    _marker = MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 2.8; cm.bottom_radius = 2.8; cm.height = 0.45
    cm.material = _mat; _marker.mesh = cm; _marker.visible = false; add_child(_marker)

func start_job(kind: String) -> String:
    active_job = kind; stage = 0; timer_t = 0.0; _hold_t = 0.0; pts.clear()
    if kind == "TAXI":
        pts = [Vector3(-8.5, 0.2, -320.0), Vector3(-18.0, 0.2, -36.0)]
        _upd("TAXI: PICK UP PASSENGER AT METRO PLAZA")
    elif kind == "CARGO":
        pts = [Vector3(18.0, 0.2, -560.0), Vector3(0.0, 0.2, 540.0)]
        _upd("CARGO: COLLECT CRATE AT SHOWROOM")
    elif kind == "DRAG":
        pts = [Vector3(4.8, 0.2, 275.0), Vector3(4.8, 0.2, 675.0)]
        _upd("1/4 MILE DRAG: LINE UP AT EXPRESSWAY")
    elif kind == "POLICE":
        pts = [Vector3(-4.8, 0.2, -160.0), Vector3(4.8, 0.2, 360.0)]
        _upd("PATROL: INTERCEPT SPEEDER ON BOULEVARD")
    return _msg_for()

func _msg_for() -> String:
    if active_job == "TAXI": return "TAXI: PICK UP PASSENGER" if stage == 0 else "TAXI: DROP AT ACADEMY GATE"
    if active_job == "CARGO": return "CARGO: LOAD AT SHOWROOM" if stage == 0 else "CARGO: DELIVER TO TOLL PLAZA"
    if active_job == "DRAG": return "DRAG: STOP AT START LINE" if stage == 0 else "DRAG GO! FULL THROTTLE!"
    return "POLICE: PATROL CHECKPOINT 1" if stage == 0 else "POLICE: BUST SUSPECT ON HIGHWAY!"

func _upd(_txt: String) -> void:
    if stage < pts.size(): _marker.visible = true; _marker.global_position = pts[stage]
    else: _marker.visible = false

func stop_job() -> void: active_job = ""; pts.clear(); _marker.visible = false
func get_target() -> Vector3: return pts[stage] if (active_job != "" and stage < pts.size()) else Vector3.ZERO

func step(delta: float, veh, kmh: float) -> String:
    if active_job == "" or stage >= pts.size(): return ""
    if stage == 1: timer_t += delta
    var d: float = veh.global_position.distance_to(pts[stage])
    if active_job == "DRAG" and stage == 0:
        if d < 5.0 and kmh < 3.0:
            _hold_t += delta
            if _hold_t >= 0.8: stage = 1; timer_t = 0.0; _upd(""); return "GREEN LIGHT! GO! 400M SPRINT!"
            return "STAGE AT START... %.1fs" % (0.8 - _hold_t)
        return ""
    if d < 6.5 and (stage == 1 or kmh < 18.0 or active_job == "POLICE"):
        stage += 1
        if stage >= pts.size():
            var rw: int = 250 if (active_job == "DRAG" and timer_t < 15.5) else (220 if active_job == "CARGO" else 180)
            var title: String = "%s DONE (%.1fs)" % [active_job, timer_t]
            stop_job(); job_finished.emit(title, rw, int(rw * 0.7)); return ""
        _upd(""); return _msg_for()
    return ""
