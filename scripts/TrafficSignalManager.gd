extends Node3D

signal red_light_jumped
enum Phase { GREEN, AMBER, RED }

var ns_phase: int = Phase.GREEN
var ew_phase: int = Phase.RED
var _timer: float = 0.0
var _cycle_step: int = 0 # 0:NS_G(12s), 1:NS_A(3s), 2:ALL_R1(1s), 3:EW_G(12s), 4:EW_A(3s), 5:ALL_R2(1s)
const DURATIONS := [12.0, 3.0, 1.0, 12.0, 3.0, 1.0]

var mats := {}
var timer_lbls: Array[Label3D] = []
var _prev_veh_pos := Vector3.ZERO

func _ready() -> void:
    for k in ["ns_r", "ns_a", "ns_g", "ew_r", "ew_a", "ew_g"]:
        var m := StandardMaterial3D.new(); m.albedo_color = Color(0.12, 0.12, 0.12); m.emission_enabled = true
        m.emission = Color.RED if k.ends_with("r") else (Color(1.0, 0.65, 0.0) if k.ends_with("a") else Color(0.1, 1.0, 0.35))
        m.emission_energy_multiplier = 0.0; mats[k] = m
    _build_gantries()
    _apply_phases()

func _build_gantries() -> void:
    var pole_m := StandardMaterial3D.new(); pole_m.albedo_color = Color(0.18, 0.20, 0.24); pole_m.metallic = 0.7; pole_m.roughness = 0.35
    var spots := [
        [Vector3(-12.5, 0, -14.0), 0.0, "ns"], [Vector3(12.5, 0, 14.0), 180.0, "ns"],
        [Vector3(14.0, 0, -12.5), 90.0, "ew"], [Vector3(-14.0, 0, 12.5), -90.0, "ew"]
    ]
    for sp in spots:
        var g := Node3D.new(); g.position = sp[0]; g.rotation_degrees = Vector3(0, sp[1], 0); add_child(g)
        var p := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.11; cm.bottom_radius = 0.14; cm.height = 5.8
        p.mesh = cm; p.material_override = pole_m; p.position = Vector3(0, 2.9, 0); g.add_child(p)
        var arm := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(4.2, 0.16, 0.16)
        arm.mesh = bm; arm.material_override = pole_m; arm.position = Vector3(2.0, 5.6, 0); g.add_child(arm)
        var box := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(0.46, 1.25, 0.36)
        box.mesh = bx; box.material_override = pole_m; box.position = Vector3(3.6, 5.2, 0); g.add_child(box)
        var px: String = sp[2]
        for li in [[0.36, px + "_r"], [0.0, px + "_a"], [-0.36, px + "_g"]]:
            for zp in [-0.19, 0.19]:
                var bulb := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.12; sm.radial_segments = 8; sm.rings = 4
                bulb.mesh = sm; bulb.material_override = mats[li[1]]; bulb.position = Vector3(3.6, 5.2 + li[0], zp); g.add_child(bulb)
        var tl := Label3D.new(); tl.text = "12"; tl.font_size = 38; tl.pixel_size = 0.012; tl.position = Vector3(2.8, 5.2, 0.22)
        tl.modulate = Color(1.0, 0.8, 0.2); g.add_child(tl); timer_lbls.append(tl)

func _apply_phases() -> void:
    ns_phase = Phase.GREEN if _cycle_step == 0 else (Phase.AMBER if _cycle_step == 1 else Phase.RED)
    ew_phase = Phase.GREEN if _cycle_step == 3 else (Phase.AMBER if _cycle_step == 4 else Phase.RED)
    mats["ns_g"].emission_energy_multiplier = 3.2 if ns_phase == Phase.GREEN else 0.0
    mats["ns_a"].emission_energy_multiplier = 3.2 if ns_phase == Phase.AMBER else 0.0
    mats["ns_r"].emission_energy_multiplier = 3.2 if ns_phase == Phase.RED else 0.0
    mats["ew_g"].emission_energy_multiplier = 3.2 if ew_phase == Phase.GREEN else 0.0
    mats["ew_a"].emission_energy_multiplier = 3.2 if ew_phase == Phase.AMBER else 0.0
    mats["ew_r"].emission_energy_multiplier = 3.2 if ew_phase == Phase.RED else 0.0

func get_phase(axis: String) -> int: return ns_phase if axis == "NS" else ew_phase
func is_ped_walk(axis: String) -> bool: return ew_phase == Phase.RED if axis == "NS" else ns_phase == Phase.RED

func step(delta: float, veh_pos: Vector3, veh_kmh: float) -> bool:
    _timer += delta
    var lim: float = DURATIONS[_cycle_step]
    if _timer >= lim:
        _timer = 0.0; _cycle_step = (_cycle_step + 1) % DURATIONS.size(); _apply_phases()
    var rem: int = maxi(1, int(ceil(DURATIONS[_cycle_step] - _timer)))
    for tl in timer_lbls: tl.text = "%02d" % rem
    var jumped: bool = false
    if _prev_veh_pos != Vector3.ZERO and veh_kmh > 8.0 and absf(veh_pos.x) < 11.5 and absf(veh_pos.z) < 16.0:
        if ns_phase == Phase.RED and ((_prev_veh_pos.z < -13.0 and veh_pos.z >= -13.0) or (_prev_veh_pos.z > 13.0 and veh_pos.z <= 13.0)):
            jumped = true
        elif ew_phase == Phase.RED and absf(veh_pos.z) < 11.5 and ((_prev_veh_pos.x < -13.0 and veh_pos.x >= -13.0) or (_prev_veh_pos.x > 13.0 and veh_pos.x <= 13.0)):
            jumped = true
    _prev_veh_pos = veh_pos
    if jumped: red_light_jumped.emit()
    return jumped
