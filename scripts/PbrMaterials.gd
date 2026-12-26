extends RefCounted

var asphalt: StandardMaterial3D
var grass: StandardMaterial3D
var concrete: StandardMaterial3D
var curb: StandardMaterial3D
var gravel: StandardMaterial3D
var line_white: StandardMaterial3D
var line_yellow: StandardMaterial3D
var wood: StandardMaterial3D
var foliage: StandardMaterial3D
var facade_glass: StandardMaterial3D
var facade_brick: StandardMaterial3D
var facade_stucco: StandardMaterial3D
var dash_leather: StandardMaterial3D
var tire_rubber: StandardMaterial3D

func _init() -> void:
    _build_terrain_mats()
    _build_arch_mats()
    _build_vehicle_mats()

func _noise_img(sz: int, freq: float, oct: int, sd: int) -> Image:
    var fn := FastNoiseLite.new()
    fn.seed = sd
    fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    fn.fractal_octaves = oct
    fn.frequency = freq
    var img := fn.get_seamless_image(sz, sz)
    img.convert(Image.FORMAT_RGBA8)
    return img

func _normal_tex(gray_img: Image, strength: float) -> ImageTexture:
    var nimg := gray_img.duplicate() as Image
    nimg.bump_map_to_normal_map(strength)
    nimg.generate_mipmaps()
    return ImageTexture.create_from_image(nimg)

func _build_terrain_mats() -> void:
    var a_base := _noise_img(512, 0.14, 4, 42)
    var a_alb := a_base.duplicate() as Image
    a_alb.adjust_bcs(0.22, 1.35, 0.0)
    # Subtle darker worn tire-track lanes
    var trk := Color(0.08, 0.085, 0.095, 0.32)
    for x0 in [78, 152, 326, 400]:
        a_alb.blend_rect( _solid_img(36, 512, trk), Rect2i(0, 0, 36, 512), Vector2i(x0, 0) )
    a_alb.generate_mipmaps()
    asphalt = StandardMaterial3D.new()
    asphalt.albedo_color = Color(0.36, 0.37, 0.40)
    asphalt.albedo_texture = ImageTexture.create_from_image(a_alb)
    asphalt.normal_enabled = true
    asphalt.normal_texture = _normal_tex(a_base, 1.6)
    asphalt.normal_scale = 0.75
    asphalt.roughness = 0.86
    asphalt.uv1_scale = Vector3(1, 24, 1)

    var g_base := _noise_img(512, 0.045, 4, 88)
    var g_alb := g_base.duplicate() as Image
    g_alb.adjust_bcs(0.38, 1.25, 1.0)
    g_alb.generate_mipmaps()
    grass = StandardMaterial3D.new()
    grass.albedo_color = Color(0.34, 0.50, 0.24)
    grass.albedo_texture = ImageTexture.create_from_image(g_alb)
    grass.normal_enabled = true
    grass.normal_texture = _normal_tex(g_base, 1.2)
    grass.normal_scale = 0.65
    grass.roughness = 0.94
    grass.uv1_scale = Vector3(120, 120, 1)

    var gr_base := _noise_img(256, 0.16, 3, 19)
    gr_base.generate_mipmaps()
    gravel = StandardMaterial3D.new()
    gravel.albedo_color = Color(0.45, 0.42, 0.38)
    gravel.albedo_texture = ImageTexture.create_from_image(gr_base)
    gravel.roughness = 0.95
    gravel.uv1_scale = Vector3(4, 30, 1)

    line_white = StandardMaterial3D.new()
    line_white.albedo_color = Color(0.90, 0.91, 0.93)
    line_white.roughness = 0.72

    line_yellow = StandardMaterial3D.new()
    line_yellow.albedo_color = Color(0.94, 0.76, 0.16)
    line_yellow.roughness = 0.70

func _solid_img(w: int, h: int, col: Color) -> Image:
    var im := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
    im.fill(col)
    return im

func _build_arch_mats() -> void:
    var c_img := _noise_img(256, 0.08, 3, 7)
    c_img.adjust_bcs(0.45, 1.15, 0.0)
    c_img.generate_mipmaps()
    concrete = StandardMaterial3D.new()
    concrete.albedo_color = Color(0.68, 0.69, 0.71)
    concrete.albedo_texture = ImageTexture.create_from_image(c_img)
    concrete.roughness = 0.88

    curb = concrete.duplicate()
    curb.albedo_color = Color(0.58, 0.59, 0.62)
    curb.uv1_scale = Vector3(1, 20, 1)

    facade_glass = _make_window_mat(Color(0.62, 0.66, 0.72), Color(0.14, 0.24, 0.34), 0.18, 0.35)
    facade_brick = _make_window_mat(Color(0.56, 0.33, 0.26), Color(0.16, 0.20, 0.24), 0.45, 0.18)
    facade_stucco = _make_window_mat(Color(0.76, 0.73, 0.66), Color(0.18, 0.22, 0.27), 0.52, 0.15)

    wood = StandardMaterial3D.new()
    wood.albedo_color = Color(0.32, 0.21, 0.13)
    wood.roughness = 0.92

    foliage = StandardMaterial3D.new()
    foliage.albedo_color = Color.WHITE
    foliage.vertex_color_use_as_albedo = true
    foliage.roughness = 0.85

func _make_window_mat(wall: Color, win: Color, rough: float, met: float) -> StandardMaterial3D:
    var im := Image.create_empty(512, 512, false, Image.FORMAT_RGBA8)
    im.fill(wall)
    var frame := wall.darkened(0.38)
    for row in 4:
        for col in 4:
            var rx := 18 + col * 124
            var ry := 20 + row * 124
            im.fill_rect(Rect2i(rx - 4, ry - 4, 96, 86), frame)
            im.fill_rect(Rect2i(rx, ry, 88, 78), win)
            im.fill_rect(Rect2i(rx + 42, ry, 4, 78), frame)
    im.generate_mipmaps()
    var m := StandardMaterial3D.new()
    m.albedo_texture = ImageTexture.create_from_image(im)
    m.roughness = rough
    m.metallic = met
    m.uv1_triplanar = true
    m.uv1_scale = Vector3(0.08, 0.08, 0.08)
    return m

func _build_vehicle_mats() -> void:
    var d_img := _noise_img(256, 0.28, 3, 55)
    d_img.adjust_bcs(0.28, 1.2, 0.0)
    d_img.generate_mipmaps()
    dash_leather = StandardMaterial3D.new()
    dash_leather.albedo_color = Color(0.14, 0.15, 0.17)
    dash_leather.albedo_texture = ImageTexture.create_from_image(d_img)
    dash_leather.roughness = 0.72

    var t_img := _noise_img(256, 0.35, 3, 99)
    t_img.adjust_bcs(0.25, 1.4, 0.0)
    t_img.generate_mipmaps()
    tire_rubber = StandardMaterial3D.new()
    tire_rubber.albedo_color = Color(0.11, 0.11, 0.12)
    tire_rubber.albedo_texture = ImageTexture.create_from_image(t_img)
    tire_rubber.roughness = 0.86
