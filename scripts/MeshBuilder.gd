extends RefCounted

static func catmull_row(pts: Array, subs: int = 3) -> Array:
    if pts.size() < 4: return pts
    var out: Array = []
    for i in range(pts.size() - 1):
        var p0: Vector3 = pts[maxi(0, i - 1)]
        var p1: Vector3 = pts[i]
        var p2: Vector3 = pts[i + 1]
        var p3: Vector3 = pts[mini(pts.size() - 1, i + 2)]
        for s in subs:
            var t: float = float(s) / float(subs)
            var t2: float = t * t; var t3: float = t2 * t
            var v: Vector3 = 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
            out.append(v)
    out.append(pts[pts.size() - 1])
    return out

static func loft_grid(rows: Array, flip: bool = false, ao_rows: Array = []) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rc: int = rows.size()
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
    st.set_color(ca); st.set_uv(ua); st.add_vertex(a)
    st.set_color(cb); st.set_uv(ub); st.add_vertex(b)
    st.set_color(cc); st.set_uv(uc); st.add_vertex(c)

static func build_hood_mesh() -> ArrayMesh:
    var prof := [
        [2.38, 0.34, 0.60, 0.00, 0.78], [2.28, 0.54, 0.80, 0.015, 0.94], [2.00, 0.68, 0.89, 0.032, 1.0],
        [1.56, 0.77, 0.91, 0.042, 1.0], [1.06, 0.84, 0.88, 0.024, 1.0], [0.82, 0.87, 0.84, 0.00, 0.88]
    ]
    var rows: Array = []; var aos: Array = []
    for p in prof:
        var z: float = p[0]; var y: float = p[1]; var hw: float = p[2]; var cr: float = p[3]
        var raw := [
            Vector3(hw, y - 0.06, z), Vector3(hw * 0.62, y + cr * 0.6, z),
            Vector3(hw * 0.22, y + cr, z), Vector3(0.0, y + cr * 0.75, z),
            Vector3(-hw * 0.22, y + cr, z), Vector3(-hw * 0.62, y + cr * 0.6, z), Vector3(-hw, y - 0.06, z)
        ]
        rows.append(catmull_row(raw, 2)); aos.append(p[4])
    return loft_grid(rows, false, aos)

static func build_roof_trunk_mesh() -> ArrayMesh:
    var prof := [
        [0.42, 1.30, 0.66], [0.10, 1.35, 0.71], [-0.45, 1.34, 0.71], [-0.98, 1.24, 0.73],
        [-1.48, 0.95, 0.82], [-1.90, 0.88, 0.84], [-2.18, 0.92, 0.81], [-2.28, 0.72, 0.79]
    ]
    var rows: Array = []
    for p in prof:
        var z: float = p[0]; var y: float = p[1]; var hw: float = p[2]
        var raw := [Vector3(hw, y - 0.06, z), Vector3(hw * 0.56, y + 0.015, z), Vector3(0.0, y + 0.032, z), Vector3(-hw * 0.56, y + 0.015, z), Vector3(-hw, y - 0.06, z)]
        rows.append(catmull_row(raw, 2))
    return loft_grid(rows, false)
static func build_flank_mesh(sx: float) -> ArrayMesh:
    var z_pts := [2.30, 1.92, 1.38, 0.82, 0.10, -0.78, -1.36, -1.90, -2.26]
    var rows: Array = []; var aos: Array = []
    for z in z_pts:
        var is_arch: bool = (absf(z - 1.38) < 0.25 or absf(z + 1.36) < 0.25)
        var arch: float = 0.075 if is_arch else 0.0
        var taper: float = 0.82 if z > 2.0 else (0.87 if z < -2.0 else 0.95)
        var top_y: float = 0.62 if z > 1.8 else (0.85 if z < -1.2 else 0.79)
        var raw := [
            Vector3(sx * taper * 0.92, top_y, z), Vector3(sx * (taper + arch), top_y * 0.68, z),
            Vector3(sx * (taper * 0.98), top_y * 0.42, z), Vector3(sx * (taper * 0.93), 0.20, z)
        ]
        rows.append(catmull_row(raw, 2))
        aos.append(0.84 if is_arch else 1.0)
    return loft_grid(rows, sx < 0.0, aos)

static func build_wheel_well(sx: float, z_c: float) -> ArrayMesh:
    var rows: Array = []
    var r_x: float = sx * 0.68
    var r_out: float = sx * 0.96
    var segs := 10
    var inner_r: Array = []; var outer_r: Array = []
    for i in segs + 1:
        var a: float = lerpf(0.0, PI, float(i) / float(segs))
        var cz: float = z_c + cos(a) * 0.45
        var cy: float = 0.34 + sin(a) * 0.44
        inner_r.append(Vector3(r_x, cy, cz))
        outer_r.append(Vector3(r_out, cy, cz))
    rows.append(inner_r); rows.append(outer_r)
    return loft_grid(rows, sx < 0.0, [0.35, 0.55])

static func build_dash_mesh() -> ArrayMesh:
    var rows: Array = []; var aos: Array = []
    var z_pts := [1.04, 0.90, 0.74, 0.58]
    var y_pts := [0.80, 0.89, 0.87, 0.70]
    var ao_v := [0.65, 0.95, 1.0, 0.78]
    for i in z_pts.size():
        var z: float = z_pts[i]; var y: float = y_pts[i]; var r: Array = []
        for j in 9:
            var x: float = lerpf(0.76, -0.76, float(j) / 8.0)
            var hump: float = 0.085 if (x > 0.14 and x < 0.60 and i >= 1 and i <= 2) else 0.0
            r.append(Vector3(x, y + hump, z))
        rows.append(r); aos.append(ao_v[i])
    return loft_grid(rows, false, aos)
