extends RefCounted

static func catmull_row(pts: Array, subs: int = 3) -> Array:
    if pts.size() < 4: return pts
    var out: Array = []
    for i in range(pts.size() - 1):
        var p0: Vector3 = pts[maxi(0, i - 1)]; var p1: Vector3 = pts[i]
        var p2: Vector3 = pts[i + 1]; var p3: Vector3 = pts[mini(pts.size() - 1, i + 2)]
        for s in subs:
            var t: float = float(s) / float(subs); var t2: float = t * t; var t3: float = t2 * t
            out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
    out.append(pts[pts.size() - 1]); return out

static func loft_grid(rows: Array, flip: bool = false, ao_rows: Array = []) -> ArrayMesh:
    var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rc: int = rows.size()
    for i in range(rc - 1):
        var r0: Array = rows[i]; var r1: Array = rows[i + 1]; var cc: int = r0.size()
        var v0_uv: float = float(i) / float(rc - 1); var v1_uv: float = float(i + 1) / float(rc - 1)
        var a0: float = float(ao_rows[i]) if i < ao_rows.size() else 1.0
        var a1: float = float(ao_rows[i + 1]) if (i + 1) < ao_rows.size() else 1.0
        for j in range(cc - 1):
            var u0: float = float(j) / float(cc - 1); var u1: float = float(j + 1) / float(cc - 1)
            var p00: Vector3 = r0[j]; var p01: Vector3 = r0[j + 1]; var p10: Vector3 = r1[j]; var p11: Vector3 = r1[j + 1]
            var c0 := Color(a0, a0, a0, 1.0); var c1 := Color(a1, a1, a1, 1.0)
            if not flip:
                _tri(st, p00, Vector2(u0, v0_uv), c0, p01, Vector2(u1, v0_uv), c0, p11, Vector2(u1, v1_uv), c1)
                _tri(st, p00, Vector2(u0, v0_uv), c0, p11, Vector2(u1, v1_uv), c1, p10, Vector2(u0, v1_uv), c1)
            else:
                _tri(st, p00, Vector2(u0, v0_uv), c0, p11, Vector2(u1, v1_uv), c1, p01, Vector2(u1, v0_uv), c0)
                _tri(st, p00, Vector2(u0, v0_uv), c0, p10, Vector2(u0, v1_uv), c1, p11, Vector2(u1, v1_uv), c1)
    st.index(); st.generate_normals(); st.generate_tangents(); return st.commit()

static func _tri(st: SurfaceTool, a: Vector3, ua: Vector2, ca: Color, b: Vector3, ub: Vector2, cb: Color, c: Vector3, uc: Vector2, cc: Color) -> void:
    st.set_color(ca); st.set_uv(ua); st.add_vertex(a); st.set_color(cb); st.set_uv(ub); st.add_vertex(b); st.set_color(cc); st.set_uv(uc); st.add_vertex(c)

static func build_hood_mesh() -> ArrayMesh:
    var prof := [[2.38, 0.30, 0.56, 0.0, 0.72], [2.30, 0.50, 0.78, 0.015, 0.92], [2.02, 0.67, 0.89, 0.032, 1.0],
        [1.56, 0.77, 0.92, 0.046, 1.0], [1.04, 0.84, 0.89, 0.025, 1.0], [0.80, 0.87, 0.84, 0.0, 0.88]]
    var rows: Array = []; var aos: Array = []
    for p in prof:
        var z: float = p[0]; var y: float = p[1]; var hw: float = p[2]; var cr: float = p[3]
        rows.append(catmull_row([Vector3(hw, y - 0.08, z), Vector3(hw * 0.64, y + cr * 0.6, z), Vector3(hw * 0.22, y + cr, z), Vector3(0.0, y + cr * 0.78, z), Vector3(-hw * 0.22, y + cr, z), Vector3(-hw * 0.64, y + cr * 0.6, z), Vector3(-hw, y - 0.08, z)], 2))
        aos.append(p[4])
    return loft_grid(rows, false, aos)

static func build_roof_trunk_mesh() -> ArrayMesh:
    var prof := [[0.44, 1.29, 0.64], [0.10, 1.36, 0.71], [-0.46, 1.35, 0.71], [-1.02, 1.23, 0.74], [-1.52, 0.94, 0.83], [-1.92, 0.88, 0.85], [-2.18, 0.93, 0.82], [-2.30, 0.70, 0.78], [-2.26, 0.34, 0.74]]
    var rows: Array = []
    for p in prof:
        var z: float = p[0]; var y: float = p[1]; var hw: float = p[2]
        rows.append(catmull_row([Vector3(hw, y - 0.07, z), Vector3(hw * 0.56, y + 0.015, z), Vector3(0.0, y + 0.035, z), Vector3(-hw * 0.56, y + 0.015, z), Vector3(-hw, y - 0.07, z)], 2))
    return loft_grid(rows, false)

static func build_flank_mesh(sx: float) -> ArrayMesh:
    var z_pts := [2.30, 2.02, 1.66, 1.38, 1.08, 0.55, 0.0, -0.65, -1.10, -1.36, -1.66, -2.02, -2.26]
    var rows: Array = []; var aos: Array = []
    for z in z_pts:
        var arch: float = 0.085 if (absf(z - 1.38) < 0.32 or absf(z + 1.36) < 0.32) else 0.0
        var taper: float = 0.80 if z > 2.05 else (0.85 if z < -2.0 else 0.95)
        var top_y: float = 0.62 if z > 1.85 else (0.86 if z < -1.25 else 0.80)
        rows.append(catmull_row([Vector3(sx * taper * 0.88, top_y, z), Vector3(sx * (taper + arch), top_y * 0.70, z), Vector3(sx * (taper * 0.99 + arch * 0.5), top_y * 0.42, z), Vector3(sx * (taper * 0.91), 0.19, z)], 2))
        aos.append(0.84 if arch > 0.0 else 1.0)
    return loft_grid(rows, sx < 0.0, aos)
static func build_wheel_well(sx: float, z_c: float) -> ArrayMesh:
    var inner_r: Array = []; var outer_r: Array = []
    for i in 13:
        var a: float = lerpf(-0.1, PI + 0.1, float(i) / 12.0)
        inner_r.append(Vector3(sx * 0.66, 0.34 + sin(a) * 0.45, z_c + cos(a) * 0.46))
        outer_r.append(Vector3(sx * 0.96, 0.34 + sin(a) * 0.45, z_c + cos(a) * 0.46))
    return loft_grid([inner_r, outer_r], sx < 0.0, [0.30, 0.55])

static func build_fender_lip(sx: float, z_c: float) -> ArrayMesh:
    var r0: Array = []; var r1: Array = []
    for i in 13:
        var a: float = lerpf(-0.08, PI + 0.08, float(i) / 12.0)
        r0.append(Vector3(sx * 0.94, 0.35 + sin(a) * 0.45, z_c + cos(a) * 0.46))
        r1.append(Vector3(sx * 0.99, 0.35 + sin(a) * 0.50, z_c + cos(a) * 0.51))
    return loft_grid([r0, r1], sx < 0.0, [0.78, 1.0])

static func build_dash_mesh() -> ArrayMesh:
    var rows: Array = []; var aos: Array = []
    var z_pts := [1.04, 0.90, 0.74, 0.58]; var y_pts := [0.80, 0.89, 0.87, 0.70]; var ao_v := [0.65, 0.95, 1.0, 0.78]
    for i in z_pts.size():
        var z: float = z_pts[i]; var y: float = y_pts[i]; var r: Array = []
        for j in 9:
            var x: float = lerpf(0.76, -0.76, float(j) / 8.0)
            r.append(Vector3(x, y + (0.085 if (x > 0.14 and x < 0.60 and i >= 1 and i <= 2) else 0.0), z))
        rows.append(r); aos.append(ao_v[i])
    return loft_grid(rows, false, aos)

static func build_tire_lathe(r_out: float = 0.36, r_in: float = 0.22, w: float = 0.25) -> ArrayMesh:
    var prof := [Vector2(r_in, -w * 0.45), Vector2(r_out * 0.90, -w * 0.52), Vector2(r_out, -w * 0.36), Vector2(r_out, w * 0.36), Vector2(r_out * 0.90, w * 0.52), Vector2(r_in, w * 0.45)]
    var rows: Array = []
    for i in 21:
        var a: float = lerpf(0.0, TAU, float(i) / 20.0); var ring: Array = []
        for p: Vector2 in prof: ring.append(Vector3(p.y, sin(a) * p.x, cos(a) * p.x))
        rows.append(ring)
    return loft_grid(rows, false)

static func build_seat_mesh() -> ArrayMesh:
    var rows: Array = []
    var specs := [[-0.24, 0.36, 0.24, 0.04], [-0.04, 0.39, 0.23, 0.05], [0.06, 0.46, 0.22, 0.07], [0.16, 0.72, 0.23, 0.06], [0.22, 0.98, 0.19, 0.04], [0.25, 1.15, 0.12, 0.02]]
    for sp in specs:
        var z: float = sp[0]; var y: float = sp[1]; var hw: float = sp[2]; var b: float = sp[3]
        rows.append(catmull_row([Vector3(hw, y + b, z), Vector3(hw * 0.5, y, z), Vector3(0.0, y, z), Vector3(-hw * 0.5, y, z), Vector3(-hw, y + b, z)], 2))
    return loft_grid(rows, false)

static func build_limb_mesh(r1: float, r2: float, length: float) -> ArrayMesh:
    var rows: Array = []
    for i in 5:
        var t: float = float(i) / 4.0; var z: float = lerpf(-length * 0.5, length * 0.5, t)
        var rad: float = lerpf(r2, r1, t) * (1.0 + 0.12 * sin(PI * t))
        var ring: Array = []
        for j in 9: var a: float = lerpf(0.0, TAU, float(j) / 8.0); ring.append(Vector3(cos(a) * rad, sin(a) * rad, z))
        rows.append(ring)
    return loft_grid(rows, true)

static func build_torso_mesh(w_sh: float = 0.21, w_wst: float = 0.15, h: float = 0.48) -> ArrayMesh:
    var rows: Array = []
    var specs := [[0.0, w_wst, 0.10], [0.16, w_wst * 1.05, 0.11], [0.34, w_sh * 0.92, 0.125], [0.46, w_sh, 0.115], [h, 0.08, 0.07]]
    for sp in specs:
        var y: float = sp[0]; var rx: float = sp[1]; var rz: float = sp[2]; var ring: Array = []
        for j in 11: var a: float = lerpf(0.0, TAU, float(j) / 10.0); ring.append(Vector3(cos(a) * rx, y, sin(a) * rz))
        rows.append(ring)
    return loft_grid(rows, false)
