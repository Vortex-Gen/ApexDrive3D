extends RefCounted

var car_paint: ShaderMaterial; var windshield_mat: ShaderMaterial; var asphalt_mat: ShaderMaterial
var foliage_mat: ShaderMaterial; var facade_glass: ShaderMaterial; var facade_stucco: ShaderMaterial
var facade_brick: ShaderMaterial; var grass: StandardMaterial3D; var concrete: StandardMaterial3D
var curb: StandardMaterial3D; var gravel: StandardMaterial3D; var line_white: StandardMaterial3D
var line_yellow: StandardMaterial3D; var wood: StandardMaterial3D; var dash_leather: StandardMaterial3D
var perf_leather: StandardMaterial3D; var tire_rubber: StandardMaterial3D; var tire_sidewall: StandardMaterial3D
var brushed_alum: StandardMaterial3D; var lamp_pool_mat: StandardMaterial3D; var lamp_head_mat: StandardMaterial3D

func _init() -> void:
    _build_terrain_mats(); _build_arch_mats(); _build_vehicle_mats()

func _noise_img(sz: int, freq: float, oct: int, sd: int) -> Image:
    var fn := FastNoiseLite.new(); fn.seed = sd; fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    fn.fractal_octaves = oct; fn.frequency = freq
    var img := fn.get_seamless_image(sz, sz); img.convert(Image.FORMAT_RGBA8); return img

func _norm_tex(gray: Image, strength: float) -> ImageTexture:
    var ni: Image = gray.duplicate() as Image; ni.bump_map_to_normal_map(strength); ni.generate_mipmaps()
    return ImageTexture.create_from_image(ni)

func _solid_img(w: int, h: int, col: Color) -> Image:
    var im := Image.create_empty(w, h, false, Image.FORMAT_RGBA8); im.fill(col); return im

func _build_terrain_mats() -> void:
    var a_base := _noise_img(512, 0.35, 3, 42); var a_alb: Image = a_base.duplicate() as Image
    a_alb.adjust_bcs(0.18, 1.15, 0.0)
    for x0 in [78, 152, 326, 400]:
        a_alb.blend_rect(_solid_img(36, 512, Color(0.07, 0.075, 0.085, 0.36)), Rect2i(0, 0, 36, 512), Vector2i(x0, 0))
    a_alb.generate_mipmaps()
    asphalt_mat = ShaderMaterial.new(); asphalt_mat.shader = preload("res://shaders/road_wet.gdshader")
    asphalt_mat.set_shader_parameter("albedo_tex", ImageTexture.create_from_image(a_alb))
    asphalt_mat.set_shader_parameter("normal_tex", _norm_tex(a_base, 1.8)); asphalt_mat.set_shader_parameter("uv_scale", Vector2(1.0, 10.0))
    var g_base := _noise_img(512, 0.05, 4, 88); var g_alb: Image = g_base.duplicate() as Image
    g_alb.adjust_bcs(0.40, 1.25, 1.0); g_alb.generate_mipmaps()
    grass = StandardMaterial3D.new(); grass.albedo_color = Color(0.28, 0.50, 0.20); grass.albedo_texture = ImageTexture.create_from_image(g_alb)
    grass.normal_enabled = true; grass.normal_texture = _norm_tex(g_base, 1.3); grass.normal_enabled = false; grass.roughness = 0.96; grass.uv1_scale = Vector3(36, 36, 1)
    var gr := _noise_img(256, 0.18, 3, 19); gr.generate_mipmaps()
    gravel = StandardMaterial3D.new(); gravel.albedo_color = Color(0.44, 0.41, 0.37); gravel.albedo_texture = ImageTexture.create_from_image(gr)
    gravel.roughness = 0.95; gravel.uv1_scale = Vector3(4, 30, 1)
    line_white = StandardMaterial3D.new(); line_white.albedo_color = Color(0.90, 0.91, 0.93); line_white.roughness = 0.68
    line_yellow = StandardMaterial3D.new(); line_yellow.albedo_color = Color(0.94, 0.76, 0.16); line_yellow.roughness = 0.66
func _build_arch_mats() -> void:
    var c_img := _noise_img(256, 0.09, 3, 7); c_img.adjust_bcs(0.46, 1.2, 0.0); c_img.generate_mipmaps()
    concrete = StandardMaterial3D.new(); concrete.albedo_color = Color(0.66, 0.67, 0.69); concrete.albedo_texture = ImageTexture.create_from_image(c_img)
    concrete.normal_enabled = true; concrete.normal_texture = _norm_tex(c_img, 1.1); concrete.roughness = 0.88
    curb = concrete.duplicate(); curb.albedo_color = Color(0.56, 0.58, 0.61); curb.uv1_scale = Vector3(1, 20, 1)
    var fsh := preload("res://shaders/building_facade.gdshader")
    facade_glass = ShaderMaterial.new(); facade_glass.shader = fsh; facade_glass.set_shader_parameter("wall_col", Vector3(0.42, 0.47, 0.54))
    facade_stucco = ShaderMaterial.new(); facade_stucco.shader = fsh; facade_stucco.set_shader_parameter("wall_col", Vector3(0.74, 0.71, 0.64))
    facade_brick = ShaderMaterial.new(); facade_brick.shader = fsh; facade_brick.set_shader_parameter("wall_col", Vector3(0.56, 0.34, 0.27))
    wood = StandardMaterial3D.new(); wood.albedo_color = Color(0.30, 0.20, 0.13); wood.roughness = 0.92
    lamp_head_mat = StandardMaterial3D.new(); lamp_head_mat.albedo_color = Color(1.0, 0.94, 0.78); lamp_head_mat.emission_enabled = true
    lamp_head_mat.emission = Color(1.0, 0.88, 0.60); lamp_head_mat.emission_energy_multiplier = 0.3
    lamp_pool_mat = StandardMaterial3D.new(); lamp_pool_mat.albedo_color = Color(1.0, 0.88, 0.58, 0.0)
    lamp_pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; lamp_pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var l_im := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8); var rng := RandomNumberGenerator.new(); rng.seed = 33
    for y in 128:
        for x in 128:
            var n := rng.randf_range(0.0, 0.22); var inside: bool = (Vector2((x - 63.5) / 56.0, (y - 63.5) / 56.0).length() + n) < 0.92
            l_im.set_pixel(x, y, Color(0.75 + n, 0.85 + n * 0.4, 0.70, 1.0 if inside else 0.0))
    l_im.generate_mipmaps()
    foliage_mat = ShaderMaterial.new(); foliage_mat.shader = preload("res://shaders/foliage_sway.gdshader")
    foliage_mat.set_shader_parameter("leaf_tex", ImageTexture.create_from_image(l_im))

func _build_vehicle_mats() -> void:
    car_paint = ShaderMaterial.new(); car_paint.shader = preload("res://shaders/car_paint.gdshader")
    windshield_mat = ShaderMaterial.new(); windshield_mat.shader = preload("res://shaders/windshield_mist.gdshader")
    var d_img := _noise_img(256, 0.32, 3, 55)
    for x in 256:
        if x % 32 == 0: d_img.fill_rect(Rect2i(x, 0, 2, 256), Color(0.7, 0.7, 0.7, 1.0))
    var d_alb: Image = d_img.duplicate() as Image; d_alb.adjust_bcs(0.24, 1.25, 0.0); d_alb.generate_mipmaps()
    dash_leather = StandardMaterial3D.new(); dash_leather.albedo_color = Color(0.14, 0.15, 0.17); dash_leather.albedo_texture = ImageTexture.create_from_image(d_alb)
    dash_leather.normal_enabled = true; dash_leather.normal_texture = _norm_tex(d_img, 1.2); dash_leather.normal_scale = 0.45; dash_leather.roughness = 0.72
    var p_im := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
    for y in 128:
        for x in 128: p_im.set_pixel(x, y, Color(0.05, 0.05, 0.06) if (x % 8 == 2 and y % 8 == 2) else Color(0.14, 0.15, 0.17))
    p_im.generate_mipmaps()
    perf_leather = StandardMaterial3D.new(); perf_leather.albedo_texture = ImageTexture.create_from_image(p_im); perf_leather.roughness = 0.70; perf_leather.uv1_scale = Vector3(4, 4, 1)
    var tr_im := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8); tr_im.fill(Color(0.32, 0.32, 0.34))
    for y in range(0, 256, 16):
        tr_im.fill_rect(Rect2i(0, y, 256, 4), Color(0.08, 0.08, 0.09)); tr_im.fill_rect(Rect2i(64, y, 8, 16), Color(0.08, 0.08, 0.09)); tr_im.fill_rect(Rect2i(184, y, 8, 16), Color(0.08, 0.08, 0.09))
    tr_im.generate_mipmaps()
    tire_rubber = StandardMaterial3D.new(); tire_rubber.albedo_color = Color(0.14, 0.14, 0.15); tire_rubber.albedo_texture = ImageTexture.create_from_image(tr_im)
    tire_rubber.normal_enabled = true; tire_rubber.normal_texture = _norm_tex(tr_im, 2.0); tire_rubber.roughness = 0.68
    tire_sidewall = StandardMaterial3D.new(); tire_sidewall.albedo_color = Color(0.14, 0.135, 0.13); tire_sidewall.roughness = 0.88
    var al_im := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8); var arng := RandomNumberGenerator.new(); arng.seed = 66
    for y in 128: al_im.fill_rect(Rect2i(0, y, 128, 1), Color(0.76 + arng.randf_range(-0.08, 0.08), 0.78, 0.80))
    al_im.generate_mipmaps()
    brushed_alum = StandardMaterial3D.new(); brushed_alum.albedo_texture = ImageTexture.create_from_image(al_im); brushed_alum.metallic = 0.94; brushed_alum.roughness = 0.28
