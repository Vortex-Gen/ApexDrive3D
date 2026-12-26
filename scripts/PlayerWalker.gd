extends CharacterBody3D

const BuilderClass = preload("res://scripts/HumanoidBuilder.gd")

var rig: Dictionary = {}
var col_shape: CollisionShape3D
var phase: float = 0.0
var active: bool = false

func _ready() -> void:
    collision_layer = 2; collision_mask = 1 | 2
    col_shape = CollisionShape3D.new()
    var cap := CapsuleShape3D.new(); cap.radius = 0.34; cap.height = 1.65
    col_shape.shape = cap; col_shape.position = Vector3(0, 0.88, 0); add_child(col_shape)
    rig = BuilderClass.build_person(2)
    add_child(rig["root"])
    set_active(false)

func set_active(on: bool, spawn_pos: Vector3 = Vector3.ZERO, yaw: float = 0.0) -> void:
    active = on; visible = on; col_shape.disabled = not on
    if on:
        global_position = spawn_pos; rotation = Vector3(0, yaw, 0)
        velocity = Vector3.ZERO; reset_physics_interpolation()

func step_walk(delta: float, turn_in: float, fwd_in: float, sprint: bool) -> void:
    if not active: return
    rotation.y += turn_in * 2.6 * delta
    var spd: float = (7.2 if sprint else 3.6) * fwd_in
    var fwd: Vector3 = global_transform.basis.z
    velocity.x = fwd.x * spd; velocity.z = fwd.z * spd
    if not is_on_floor(): velocity.y -= 20.0 * delta
    else: velocity.y = 0.0
    move_and_slide()
    if absf(fwd_in) > 0.05:
        phase += delta * (12.0 if sprint else 7.5)
        var sw: float = sin(phase) * (0.75 if sprint else 0.52)
        (rig["leg_l"] as Node3D).rotation.x = sw; (rig["leg_r"] as Node3D).rotation.x = -sw
        (rig["arm_l"] as Node3D).rotation.x = -sw * 0.8; (rig["arm_r"] as Node3D).rotation.x = sw * 0.8
    else:
        (rig["leg_l"] as Node3D).rotation.x = lerpf((rig["leg_l"] as Node3D).rotation.x, 0.0, delta * 10.0)
        (rig["leg_r"] as Node3D).rotation.x = lerpf((rig["leg_r"] as Node3D).rotation.x, 0.0, delta * 10.0)
        (rig["arm_l"] as Node3D).rotation.x = lerpf((rig["arm_l"] as Node3D).rotation.x, 0.0, delta * 10.0)
        (rig["arm_r"] as Node3D).rotation.x = lerpf((rig["arm_r"] as Node3D).rotation.x, 0.0, delta * 10.0)
