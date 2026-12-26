extends Node3D

const BASE_WS := "wss://stellararenapromobile.syedmohammedali1412.workers.dev/room/"
const SpecClass = preload("res://scripts/VehicleSpec.gd")

var room_id: String = "apex_cruise_v1"
var ws := WebSocketPeer.new(); var active: bool = false; var connected: bool = false; var my_slot: int = 0
var peers: Dictionary = {}; var _tx_t: float = 0.0; var _dark_m: StandardMaterial3D

func _ready() -> void:
    _dark_m = StandardMaterial3D.new(); _dark_m.albedo_color = Color(0.08, 0.09, 0.12); _dark_m.roughness = 0.7

func set_room(code: String) -> String:
    var clean := code.strip_edges().to_lower().replace(" ", "_")
    if clean.length() < 3: clean = "apex_cruise_v1"
    room_id = clean
    if active: ws.close(); active = false; connected = false; _clear_peers()
    return room_id

func toggle_online() -> String:
    if active: ws.close(); active = false; connected = false; _clear_peers(); return "NET: OFF"
    if ws.connect_to_url(BASE_WS + room_id) == OK: active = true; return "NET: SYNC..."
    return "NET: ERR"

func _clear_peers() -> void:
    for k in peers.keys():
        if is_instance_valid(peers[k]["node"]): (peers[k]["node"] as Node3D).queue_free()
    peers.clear()

func _spawn_remote(slot: int, is_b: bool, pi: int) -> Dictionary:
    var root := Node3D.new()
    var pm := StandardMaterial3D.new(); pm.metallic = 0.80; pm.roughness = 0.18
    pm.albedo_color = SpecClass.PAINTS[pi]["col"] if (pi >= 0 and pi < SpecClass.PAINTS.size()) else Color(0.90, 0.42, 0.08)
    var bm := MeshInstance3D.new(); var bx := BoxMesh.new()
    bx.size = Vector3(0.58, 0.75, 1.9) if is_b else Vector3(1.86, 0.72, 4.3)
    bx.material = pm; bm.mesh = bx; bm.position = Vector3(0, 0.62, 0); root.add_child(bm)
    var cab := MeshInstance3D.new(); var cb := BoxMesh.new()
    cb.size = Vector3(0.35, 0.45, 0.35) if is_b else Vector3(1.48, 0.50, 1.85)
    cb.material = _dark_m; cab.mesh = cb; cab.position = Vector3(0, 1.15, -0.2); root.add_child(cab)
    var lbl := Label3D.new(); lbl.text = "P%d" % slot; lbl.font_size = 34; lbl.pixel_size = 0.012
    lbl.position = Vector3(0, 2.0, 0); lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.modulate = Color(0.35, 0.92, 1.0); root.add_child(lbl)
    add_child(root)
    return {"node": root, "pos": Vector3.ZERO, "ry": 0.0, "lbl": lbl, "ts": Time.get_ticks_msec() * 0.001, "paint_m": pm}

func step(delta: float, veh, is_bike: bool) -> String:
    if not active: return "NET: OFF"
    ws.poll(); var st: int = ws.get_ready_state()
    if st == WebSocketPeer.STATE_CLOSED: active = false; connected = false; _clear_peers(); return "NET: OFF"
    connected = (st == WebSocketPeer.STATE_OPEN)
    if not connected: return "NET: SYNC..."
    while ws.get_available_packet_count() > 0:
        var msg = JSON.parse_string(ws.get_packet().get_string_from_utf8())
        if msg is Dictionary: _handle_msg(msg)
    _tx_t += delta
    if _tx_t >= 0.066:
        _tx_t = 0.0; var p: Vector3 = veh.global_position
        var pi: int = int(veh.tune.get("paint_i", -1))
        ws.send_text(JSON.stringify({"type": "veh", "x": snappedf(p.x, 0.05), "y": snappedf(p.y, 0.05), "z": snappedf(p.z, 0.05), "ry": snappedf(veh.rotation.y, 0.01), "b": 1 if is_bike else 0, "kmh": clampi(int(veh.speed_kmh), 0, 420), "pi": pi}))
    var now: float = Time.get_ticks_msec() * 0.001
    for sl in peers.keys():
        var pr: Dictionary = peers[sl]
        if now - float(pr["ts"]) > 8.0: (pr["node"] as Node3D).queue_free(); peers.erase(sl); continue
        var nd: Node3D = pr["node"]
        nd.global_position = nd.global_position.lerp(pr["pos"], clampf(delta * 12.0, 0.0, 1.0))
        nd.rotation.y = lerp_angle(nd.rotation.y, float(pr["ry"]), clampf(delta * 12.0, 0.0, 1.0))
    return "%s (%dP)" % [room_id.substr(0, 6).to_upper(), 1 + peers.size()]

func _handle_msg(msg: Dictionary) -> void:
    var t: String = str(msg.get("type", ""))
    if t == "peers": my_slot = int(msg.get("you", 0)); return
    if t == "left":
        var sl: int = int(msg.get("slot", 0))
        if peers.has(sl): (peers[sl]["node"] as Node3D).queue_free(); peers.erase(sl)
        return
    if t == "veh":
        var sl: int = int(msg.get("_slot", 0))
        if sl == 0 or sl == my_slot: return
        var pi: int = int(msg.get("pi", -1))
        if not peers.has(sl): peers[sl] = _spawn_remote(sl, int(msg.get("b", 0)) == 1, pi)
        var pr: Dictionary = peers[sl]
        var np := Vector3(float(msg.get("x", 0)), float(msg.get("y", 0)), float(msg.get("z", 0)))
        if pr["pos"] != Vector3.ZERO and pr["pos"].distance_to(np) > 120.0: pr["pos"] = np
        else: pr["pos"] = np
        pr["ry"] = float(msg.get("ry", 0)); pr["ts"] = Time.get_ticks_msec() * 0.001
        (pr["lbl"] as Label3D).text = "P%d | %d KMH" % [sl, clampi(int(msg.get("kmh", 0)), 0, 420)]
