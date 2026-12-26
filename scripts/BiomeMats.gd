extends RefCounted

var dirt_mat: StandardMaterial3D; var mud_mat: StandardMaterial3D; var sidewalk_mat: StandardMaterial3D
var metal_mat: StandardMaterial3D; var plank_mat: StandardMaterial3D; var stone_mat: StandardMaterial3D
var cone_mat: StandardMaterial3D; var cone_band_mat: StandardMaterial3D; var booth_mat: StandardMaterial3D
var billboard_mat: StandardMaterial3D; var cat_eye_mat: StandardMaterial3D; var pbr

func _init(pbr_ref) -> void:
    pbr = pbr_ref
    dirt_mat = _noise_mat(Color(0.48, 0.36, 0.24), 0.94, 0.14, 15, Vector3(8, 28, 1))
    mud_mat = _noise_mat(Color(0.24, 0.18, 0.12), 0.32, 0.08, 29, Vector3(4, 16, 1))
    sidewalk_mat = _std(Color(0.54, 0.55, 0.57), 0.05, 0.88)
    metal_mat = _std(Color(0.62, 0.65, 0.69), 0.82, 0.34)
    plank_mat = _std(Color(0.76, 0.56, 0.18), 0.25, 0.65)
    stone_mat = _std(Color(0.58, 0.52, 0.44), 0.04, 0.92)
    cone_mat = _std(Color(0.98, 0.34, 0.04), 0.05, 0.42)
    cone_band_mat = _std(Color(0.95, 0.96, 0.98), 0.10, 0.35)
    booth_mat = _std(Color(0.14, 0.32, 0.54), 0.45, 0.35)
    cat_eye_mat = StandardMaterial3D.new(); cat_eye_mat.albedo_color = Color(1.0, 0.82, 0.22)
    cat_eye_mat.emission_enabled = true; cat_eye_mat.emission = Color(1.0, 0.72, 0.15); cat_eye_mat.emission_energy_multiplier = 1.6
    var bim := Image.create_empty(256, 128, false, Image.FORMAT_RGBA8); bim.fill(Color(0.08, 0.14, 0.26))
    bim.fill_rect(Rect2i(8, 8, 240, 112), Color(0.12, 0.24, 0.44)); bim.fill_rect(Rect2i(16, 20, 224, 18), Color(0.95, 0.72, 0.18))
    bim.generate_mipmaps(); billboard_mat = StandardMaterial3D.new(); billboard_mat.albedo_texture = ImageTexture.create_from_image(bim); billboard_mat.roughness = 0.4

func _std(col: Color, met: float, rough: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new(); m.albedo_color = col; m.metallic = met; m.roughness = rough; return m

func _noise_mat(col: Color, rough: float, freq: float, sd: int, uvs: Vector3) -> StandardMaterial3D:
    var fn := FastNoiseLite.new(); fn.seed = sd; fn.frequency = freq; fn.fractal_octaves = 3
    var im := fn.get_seamless_image(256, 256); im.convert(Image.FORMAT_RGBA8); im.adjust_bcs(0.45, 1.3, 0.0); im.generate_mipmaps()
    var m := StandardMaterial3D.new(); m.albedo_color = col; m.albedo_texture = ImageTexture.create_from_image(im)
    m.roughness = rough; m.uv1_scale = uvs; return m
