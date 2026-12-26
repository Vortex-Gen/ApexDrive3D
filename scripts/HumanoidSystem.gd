extends Node3D

const BuilderClass = preload("res://scripts/HumanoidBuilder.gd")

var peds: Array = []
var signal_mgr
var env_mgr

func _ready() -> void:
    _spawn_crowd(28)
    _spawn_academy_coach()

func _spawn_academy_coach() -> void:
    var d: Dictionary = BuilderClass.build_person(0)
    var r: Node3D = d["root"]
    r.position = Vector3(-16.0, 0.12, -2.0); r.rotation_degrees = Vector3(0, 90, 0)
    add_child(r); d["is_coach"] = true; d["phase"] = 0.0; d["dodge_t"] = 0.0
    peds.append(d)

func _spawn_crowd(count: int) -> void:
    var rng := RandomNumberGenerator.new(); rng.seed = 2026
    for i in count:
        var d: Dictionary = BuilderClass.build_person(i + 1)
        var r: Node3D = d["root"]
        var is_cross: bool = (i % 4 == 0)
        var sx: float = -13.5 if (i % 2 == 0) else 13.5
        var sz: float = rng.randf_range(-190.0, 110.0)
        if is_cross:
            d["mode"] = "CROSS"; d["axis"] = "EW" if i % 8 == 0 else "NS"
            d["dir"] = 1.0 if (i % 2 == 0) else -1.0
            r.position = Vector3(-13.0 * d["dir"], 0.12, 12.8 if d["dir"] > 0 else -12.8)
        else:
            d["mode"] = "WALK"; d["dir"] = 1.0 if rng.randf() > 0.5 else -1.0
            d["base_x"] = sx; r.position = Vector3(sx, 0.12, sz)
        d["spd"] = rng.randf_range(1.25, 1.75); d["phase"] = rng.randf_range(0.0, TAU)
        d["dodge_t"] = 0.0; d["is_coach"] = false; add_child(r); peds.append(d)

func step(delta: float, veh_pos: Vector3, veh_kmh: float, horn_on: bool, qual_idx: int) -> void:
    var max_active: int = [14, 22, 30][qual_idx]
    var is_rain: bool = env_mgr != null and env_mgr.current_preset == 3
    for i in peds.size():
        var d: Dictionary = peds[i]; var r: Node3D = d["root"]
        if i >= max_active: r.visible = false; continue
        var dist: float = r.global_position.distance_to(veh_pos)
        r.visible = dist < 115.0
        if not r.visible: continue
        if d.has("umb"): (d["umb"] as Node3D).visible = is_rain
        if d.get("is_coach", false):
            d["phase"] += delta * 3.0
            (d["arm_r"] as Node3D).rotation.z = -2.2 + sin(d["phase"]) * 0.35
            continue
        var alert: bool = dist < 7.5 or (horn_on and dist < 16.0)
        if alert: d["dodge_t"] = 1.2
        elif d["dodge_t"] > 0.0: d["dodge_t"] = maxf(0.0, d["dodge_t"] - delta)

        var walking: bool = true
        if d["mode"] == "CROSS":
            var p: Vector3 = r.position
            var at_curb: bool = absf(p.x) > 10.5 and signf(p.x) == -d["dir"]
            if at_curb and signal_mgr and not signal_mgr.is_ped_walk("EW"):
                walking = false; (d["head"] as Node3D).rotation.y = sin(Time.get_ticks_msec() * 0.002 + i) * 0.55
            elif walking:
                p.x += d["dir"] * d["spd"] * (1.6 if d["dodge_t"] > 0.0 else 1.0) * delta
                if absf(p.x) > 13.5: d["dir"] = -d["dir"]
                r.position = p; r.rotation.y = (PI * 0.5) if d["dir"] > 0 else (-PI * 0.5)
        else:
            var p: Vector3 = r.position
            if d["dodge_t"] > 0.0:
                var away_x: float = signf(p.x - veh_pos.x)
                if away_x == 0.0: away_x = signf(d["base_x"])
                p.x = move_toward(p.x, d["base_x"] + away_x * 1.4, delta * 3.0)
                walking = false
            else:
                p.x = move_toward(p.x, d["base_x"], delta * 1.5)
                p.z += d["dir"] * d["spd"] * delta
                if p.z > 120.0: p.z = -210.0
                elif p.z < -210.0: p.z = 120.0
            r.position = p; r.rotation.y = 0.0 if d["dir"] > 0 else PI
        if walking:
            d["phase"] += delta * d["spd"] * 4.5
            var sw: float = sin(d["phase"]) * 0.55
            (d["leg_l"] as Node3D).rotation.x = sw; (d["leg_r"] as Node3D).rotation.x = -sw
            (d["arm_l"] as Node3D).rotation.x = -sw * 0.7; (d["arm_r"] as Node3D).rotation.x = 0.6 if is_rain else (sw * 0.7)
        else:
            (d["leg_l"] as Node3D).rotation.x = lerpf((d["leg_l"] as Node3D).rotation.x, 0.0, delta * 8.0)
            (d["leg_r"] as Node3D).rotation.x = lerpf((d["leg_r"] as Node3D).rotation.x, 0.0, delta * 8.0)
            (d["arm_l"] as Node3D).rotation.x = -0.8 if d["dodge_t"] > 0.0 else 0.0
