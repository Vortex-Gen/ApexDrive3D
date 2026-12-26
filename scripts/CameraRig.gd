extends RefCounted

var orbit_tid: int = -1; var orbit_yaw: float = 0.0; var orbit_pitch: float = 0.24
var cockpit_yaw: float = 0.0; var cockpit_pitch: float = 0.0
var orbit_idle_t: float = 0.0; var orbit_locked: bool = false; var shake_t: float = 0.0

func update_cam(cam: Camera3D, active_veh, bike, is_bike: bool, delta: float, kmh: float, space_state: PhysicsDirectSpaceState3D) -> void:
    shake_t += delta * 24.0
    var micro_y: float = sin(shake_t) * clampf(kmh / 180.0, 0.0, 1.0) * 0.008
    if active_veh.cam_mode == 2:
        if orbit_tid == -1 and kmh > 12.0 and not orbit_locked:
            cockpit_yaw = lerpf(cockpit_yaw, 0.0, clampf(delta * 3.0, 0.0, 1.0))
            cockpit_pitch = lerpf(cockpit_pitch, 0.0, clampf(delta * 3.0, 0.0, 1.0))
        var up_v: Vector3 = bike.body_root.global_transform.basis.y if is_bike else active_veh.global_transform.basis.y
        var eye_l := Vector3(0.0, 1.24 + micro_y, 0.08) if is_bike else Vector3(0.38, 1.12 + micro_y, -0.06)
        cam.global_position = active_veh.to_global(eye_l)
        var look_dir := Vector3(sin(cockpit_yaw) * 14.0, 1.02 + sin(cockpit_pitch) * 6.0, cos(cockpit_yaw) * 14.0)
        cam.look_at(active_veh.to_global(look_dir), up_v)
        cam.fov = 82.0
    elif active_veh.cam_mode == 1:
        cam.global_position = active_veh.to_global(Vector3(0.0, 1.14 + micro_y, 0.92))
        cam.look_at(active_veh.to_global(Vector3(0.0, 1.01, 22.0)), Vector3.UP)
        cam.fov = lerpf(74.0, 84.0, clampf(kmh / 140.0, 0.0, 1.0))
    else:
        if orbit_tid == -1 and kmh > 6.0 and not orbit_locked:
            orbit_idle_t += delta
            if orbit_idle_t > 2.5:
                orbit_yaw = lerpf(orbit_yaw, 0.0, clampf(delta * 2.5, 0.0, 1.0))
                orbit_pitch = lerpf(orbit_pitch, 0.24, clampf(delta * 2.5, 0.0, 1.0))
        var dist: float = 4.5 if is_bike else 6.8
        var pivot: Vector3 = active_veh.global_position + Vector3(0, 1.32, 0)
        var local_off := Vector3(sin(orbit_yaw) * cos(orbit_pitch), sin(orbit_pitch), -cos(orbit_yaw) * cos(orbit_pitch)) * dist
        var desired: Vector3 = pivot + (active_veh.global_transform.basis * local_off)
        desired.y = maxf(desired.y, active_veh.global_position.y + 0.55)
        var hit := space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pivot, desired, 1, [active_veh.get_rid()]))
        if not hit.is_empty(): desired = hit["position"] + (pivot - desired).normalized() * 0.45
        cam.global_position = cam.global_position.lerp(desired, clampf(delta * 10.0, 0.0, 1.0))
        cam.look_at(active_veh.global_position + Vector3(0, 1.02, 0), Vector3.UP)
        cam.fov = lerpf(58.0, 72.0, clampf(kmh / 160.0, 0.0, 1.0))

func update_walker_cam(cam: Camera3D, walker: Node3D, delta: float) -> void:
    var pivot: Vector3 = walker.global_position + Vector3(0, 1.45, 0)
    var off := Vector3(sin(orbit_yaw) * cos(orbit_pitch), sin(orbit_pitch), -cos(orbit_yaw) * cos(orbit_pitch)) * 3.8
    var desired: Vector3 = pivot + (walker.global_transform.basis * off)
    desired.y = maxf(desired.y, walker.global_position.y + 0.5)
    cam.global_position = cam.global_position.lerp(desired, clampf(delta * 10.0, 0.0, 1.0))
    cam.look_at(pivot, Vector3.UP); cam.fov = 65.0
