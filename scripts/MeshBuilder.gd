extends RefCounted

static func loft_grid(rows: Array, flip: bool = false) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rc: int = rows.size()
    for i in range(rc - 1):
        var r0: Array = rows[i]
        var r1: Array = rows[i + 1]
        var cc: int = r0.size()
        var v0_uv: float = float(i) / float(rc - 1)
        var v1_uv: float = float(i + 1) / float(rc - 1)
        for j in range(cc - 1):
            var u0: float = float(j) / float(cc - 1)
            var u1: float = float(j + 1) / float(cc - 1)
            var p00: Vector3 = r0[j]; var p01: Vector3 = r0[j + 1]
            var p10: Vector3 = r1[j]; var p11: Vector3 = r1[j + 1]
            if not flip:
                _tri(st, p00, Vector2(u0, v0_uv), p01, Vector2(u1, v0_uv), p11, Vector2(u1, v1_uv))
                _tri(st, p00, Vector2(u0, v0_uv), p11, Vector2(u1, v1_uv), p10, Vector2(u0, v1_uv))
            else:
                _tri(st, p00, Vector2(u0, v0_uv), p11, Vector2(u1, v1_uv), p01, Vector2(u1, v0_uv))
                _tri(st, p00, Vector2(u0, v0_uv), p10, Vector2(u0, v1_uv), p11, Vector2(u1, v1_uv))
    st.index()
    st.generate_normals()
    st.generate_tangents()
    return st.commit()

static func _tri(st: SurfaceTool, a: Vector3, ua: Vector2, b: Vector3, ub: Vector2, c: Vector3, uc: Vector2) -> void:
    st.set_uv(ua); st.add_vertex(a)
    st.set_uv(ub); st.add_vertex(b)
    st.set_uv(uc); st.add_vertex(c)

static func build_hood_mesh() -> ArrayMesh:
    var prof := [
        [2.36, 0.36, 0.62, 0.00], [2.26, 0.54, 0.80, 0.015], [1.98, 0.68, 0.89, 0.032],
        [1.54, 0.77, 0.91, 0.038], [1.04, 0.84, 0.88, 0.022], [0.82, 0.87, 0.84, 0.00]
    ]
    var rows: Array = []
    for p in prof:
        var z: float = p[0]; var y: float = p[1]; var hw: float = p[2]; var cr: float = p[3]
        rows.append([
            Vector3(hw, y - 0.05, z), Vector3(hw * 0.62, y + cr * 0.6, z),
            Vector3(hw * 0.24, y + cr, z), Vector3(0.0, y + cr * 0.72, z),
            Vector3(-hw * 0.24, y + cr, z), Vector3(-hw * 0.62, y + cr * 0.6, z),
            Vector3(-hw, y - 0.05, z)
        ])
    return loft_grid(rows, false)

static func build_roof_trunk_mesh() -> ArrayMesh:
    var prof := [
        [0.42, 1.30, 0.66], [0.10, 1.35, 0.71], [-0.45, 1.34, 0.71], [-0.98, 1.24, 0.73],
        [-1.48, 0.95, 0.82], [-1.90, 0.88, 0.84], [-2.16, 0.91, 0.81], [-2.26, 0.74, 0.79]
    ]
    var rows: Array = []
    for p in prof:
        var z: float = p[0]; var y: float = p[1]; var hw: float = p[2]
        rows.append([
            Vector3(hw, y - 0.06, z), Vector3(hw * 0.56, y + 0.015, z),
            Vector3(0.0, y + 0.03, z), Vector3(-hw * 0.56, y + 0.015, z),
            Vector3(-hw, y - 0.06, z)
        ])
    return loft_grid(rows, false)

static func build_flank_mesh(sx: float) -> ArrayMesh:
    var z_pts := [2.28, 1.90, 1.38, 0.82, 0.10, -0.78, -1.36, -1.90, -2.24]
    var rows: Array = []
    for z in z_pts:
        var arch: float = 0.065 if (absf(z - 1.38) < 0.25 or absf(z + 1.36) < 0.25) else 0.0
        var taper: float = 0.83 if z > 2.0 else (0.87 if z < -2.0 else 0.95)
        var top_y: float = 0.62 if z > 1.8 else (0.85 if z < -1.2 else 0.79)
        rows.append([
            Vector3(sx * taper * 0.92, top_y, z),
            Vector3(sx * (taper + arch), top_y * 0.68, z),
            Vector3(sx * (taper * 0.94), 0.21, z)
        ])
    return loft_grid(rows, sx < 0.0)

static func build_dash_mesh() -> ArrayMesh:
    var rows: Array = []
    var z_pts := [1.02, 0.88, 0.72, 0.58]
    var y_pts := [0.80, 0.88, 0.86, 0.70]
    for i in z_pts.size():
        var z: float = z_pts[i]; var y: float = y_pts[i]; var r: Array = []
        for j in 7:
            var x: float = lerpf(0.76, -0.76, float(j) / 6.0)
            var hump: float = 0.08 if (x > 0.14 and x < 0.60 and i >= 1 and i <= 2) else 0.0
            r.append(Vector3(x, y + hump, z))
        rows.append(r)
    return loft_grid(rows, false)
