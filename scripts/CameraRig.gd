extends RefCounted

var orbit_tid: int = -1; var orbit_yaw: float = 0.0; var orbit_pitch: float = 0.24
var cockpit_yaw: float = 0.0; var cockpit_pitch: float = 0.0
var orbit_idle_t: float = 0.0; var orbit_locked: bool = false
var shake_t: float = 0.0; var trauma: float = 0.0; var walk_bob_t: float = 0.0
var _smooth_fov: float = 60.0

func add_trauma(amount: float) -> void:
    trauma = clampf(trauma + amount, 0.0, 1.0)

func _apply_shake(cam: Camera3D, delta: float, extra_shake: Vector2 = Vector2.ZERO) -> void:
    if trauma > 0.001:
        trauma = maxf(0.0, trauma - delta * 2.4)
        var s: float = trauma * trauma
        cam.h_offset = sin(shake_t * 3.1) * 0.14 * s
        cam.v_offset = cos(shake_t * 3.7) * 0.12 * s
        cam.rotation.z += sin(shake_t * 2.5) * 0.035 * s
    cam.h_offset += extra_shake.x
    cam.v_offset += extra_shake.y

func update_cam(cam: Camera3D, active_veh, bike, is_bike: bool, delta: float, kmh: float, space_state: PhysicsDirectSpaceState3D, extra_shake: Vector2 = Vector2.ZERO) -> void:
    shake_t += delta * 26.0
    var damp: float = 1.0 - exp(-10.5 * delta)
    var micro_y: float = sin(shake_t) * clampf(kmh / 180.0, 0.0, 1.0) * 0.008
    cam.h_offset = 0.0; cam.v_offset = 0.0
    if active_veh.cam_mode == 2:
        if orbit_tid == -1 and kmh > 12.0 and not orbit_locked:
            cockpit_yaw = lerpf(cockpit_yaw, 0.0, 1.0 - exp(-3.5 * delta))
            cockpit_pitch = lerpf(cockpit_pitch, 0.0, 1.0 - exp(-3.5 * delta))
        var up_v: Vector3 = bike.body_root.global_transform.basis.y if is_bike else active_veh.global_transform.basis.y
        var eye_l := Vector3(0.0, 1.24 + micro_y, 0.08) if is_bike else Vector3(0.38, 1.12 + micro_y, -0.06)
        cam.global_position = active_veh.to_global(eye_l)
        var look_dir := Vector3(sin(cockpit_yaw) * 14.0, 1.02 + sin(cockpit_pitch) * 6.0, cos(cockpit_yaw) * 14.0)
        cam.look_at(active_veh.to_global(look_dir), up_v)
        _smooth_fov = lerpf(_smooth_fov, lerpf(80.0, 88.0, clampf(kmh / 180.0, 0.0, 1.0)), damp)
        cam.fov = _smooth_fov
    elif active_veh.cam_mode == 1:
        cam.global_position = active_veh.to_global(Vector3(0.0, 1.14 + micro_y, 0.92))
        cam.look_at(active_veh.to_global(Vector3(0.0, 1.01, 22.0)), Vector3.UP)
        _smooth_fov = lerpf(_smooth_fov, lerpf(74.0, 86.0, clampf(kmh / 150.0, 0.0, 1.0)), damp)
        cam.fov = _smooth_fov
    else:
        if orbit_tid == -1 and kmh > 6.0 and not orbit_locked:
            orbit_idle_t += delta
            if orbit_idle_t > 2.5:
                var rdamp: float = 1.0 - exp(-2.8 * delta)
                orbit_yaw = lerpf(orbit_yaw, 0.0, rdamp)
                orbit_pitch = lerpf(orbit_pitch, 0.24, rdamp)
        var dist: float = 4.5 if is_bike else 6.8
        var pivot: Vector3 = active_veh.global_position + Vector3(0, 1.32, 0)
        var local_off := Vector3(sin(orbit_yaw) * cos(orbit_pitch), sin(orbit_pitch), -cos(orbit_yaw) * cos(orbit_pitch)) * dist
        var desired: Vector3 = pivot + (active_veh.global_transform.basis * local_off)
        desired.y = maxf(desired.y, active_veh.global_position.y + 0.55)
        var hit := space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pivot, desired, 1, [active_veh.get_rid()]))
        if not hit.is_empty(): desired = hit["position"] + (pivot - desired).normalized() * 0.45
        cam.global_position = cam.global_position.lerp(desired, damp)
        cam.look_at(active_veh.global_position + Vector3(0, 1.02, 0), Vector3.UP)
        _smooth_fov = lerpf(_smooth_fov, lerpf(58.0, 77.0, clampf(kmh / 170.0, 0.0, 1.0)), damp)
        cam.fov = _smooth_fov
    _apply_shake(cam, delta, extra_shake)

func update_walker_cam(cam: Camera3D, walker: CharacterBody3D, delta: float) -> void:
    var h_spd: float = Vector2(walker.velocity.x, walker.velocity.z).length()
    var bob_y: float = 0.0; var bob_x: float = 0.0
    if h_spd > 0.4 and walker.is_on_floor():
        walk_bob_t += delta * (12.0 if h_spd > 5.0 else 8.0)
        bob_y = sin(walk_bob_t * 2.0) * 0.055
        bob_x = cos(walk_bob_t) * 0.035
    var pivot: Vector3 = walker.global_position + Vector3(0, 1.48 + bob_y, 0) + walker.global_transform.basis.x * bob_x
    var off := Vector3(sin(orbit_yaw) * cos(orbit_pitch), sin(orbit_pitch), -cos(orbit_yaw) * cos(orbit_pitch)) * 3.8
    var desired: Vector3 = pivot + (walker.global_transform.basis * off)
    desired.y = maxf(desired.y, walker.global_position.y + 0.5)
    cam.global_position = cam.global_position.lerp(desired, 1.0 - exp(-11.0 * delta))
    cam.look_at(pivot, Vector3.UP); cam.fov = 65.0
