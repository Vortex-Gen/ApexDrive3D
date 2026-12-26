extends Node

const AudioRigClass = preload("res://scripts/AudioRig.gd")
const SAVE_PATH := "user://apex_save.cfg"
const SECRET_SALT := "Ap3xDr1v3_HMAC_S3cur1ty_2026!"
const LANGS := ["en", "ur", "hi", "te", "ta"]
const LANG_LABELS := {"en": "ENGLISH", "ur": "اردو (URDU)", "hi": "हिन्दी (HINDI)", "te": "తెలుగు", "ta": "தமிழ்"}

var lang: String = "en"; var lang_chosen: bool = false; var strings: Dictionary = {}
var coins: int = 400; var xp: int = 0; var vip: bool = false; var completed: Dictionary = {}
var unlocked: Array = ["HATCH", "SEDAN", "125CC", "SBK"]
var tuning: Dictionary = {} # veh_id -> {"stage": 0, "susp_h": 0.0, "paint_i": -1}
var _voice_p: AudioStreamPlayer

func _ready() -> void:
    AudioRigClass.ensure_buses()
    _voice_p = AudioStreamPlayer.new(); _voice_p.bus = "UI_Voice"
    _voice_p.finished.connect(func(): AudioRigClass.duck_engine(false)); add_child(_voice_p)
    _load_save(); set_language(lang, false)

func _hmac(payload: String) -> String:
    var ctx := HMACContext.new()
    ctx.start(HashingContext.HASH_SHA256, SECRET_SALT.to_utf8_buffer())
    ctx.update(payload.to_utf8_buffer())
    return ctx.finish().hex_encode()

func _sig_payload() -> String:
    return "%d|%d|%s|%s|%s" % [coins, xp, str(vip), JSON.stringify(unlocked), JSON.stringify(tuning)]

func _load_save() -> void:
    var cf := ConfigFile.new()
    if cf.load(SAVE_PATH) != OK: return
    lang = str(cf.get_value("prefs", "lang", "en"))
    lang_chosen = bool(cf.get_value("prefs", "lang_chosen", false))
    coins = int(cf.get_value("prog", "coins", 400)); xp = int(cf.get_value("prog", "xp", 0))
    vip = bool(cf.get_value("prog", "vip", false)); completed = cf.get_value("prog", "completed", {})
    unlocked = cf.get_value("prog", "unlocked", ["HATCH", "SEDAN", "125CC", "SBK"])
    tuning = cf.get_value("prog", "tuning", {})
    if cf.has_section_key("sec", "sig"):
        if str(cf.get_value("sec", "sig", "")) != _hmac(_sig_payload()):
            coins = 400; xp = 0; vip = false; unlocked = ["HATCH", "SEDAN", "125CC", "SBK"]; tuning = {}
    save_all()

func save_all() -> void:
    var cf := ConfigFile.new()
    cf.set_value("prefs", "lang", lang); cf.set_value("prefs", "lang_chosen", lang_chosen)
    cf.set_value("prog", "coins", coins); cf.set_value("prog", "xp", xp); cf.set_value("prog", "vip", vip)
    cf.set_value("prog", "completed", completed); cf.set_value("prog", "unlocked", unlocked); cf.set_value("prog", "tuning", tuning)
    cf.set_value("sec", "sig", _hmac(_sig_payload())); cf.save(SAVE_PATH)

func is_unlocked(id: String) -> bool: return vip or (id in unlocked)
func unlock_veh(id: String) -> void:
    if not (id in unlocked): unlocked.append(id); save_all()
func get_tuning(id: String) -> Dictionary: return tuning.get(id, {"stage": 0, "susp_h": 0.0, "paint_i": -1})
func set_tuning(id: String, t: Dictionary) -> void: tuning[id] = t; save_all()

func set_language(code: String, mark_chosen: bool = true) -> void:
    lang = code if code in LANGS else "en"
    if mark_chosen: lang_chosen = true; save_all()
    var p := "res://localization/%s.json" % lang
    if FileAccess.file_exists(p):
        var parsed = JSON.parse_string(FileAccess.get_file_as_string(p))
        if parsed is Dictionary: strings = parsed

func tr_key(key: String) -> String: return str(strings.get(key, key))
func is_rtl() -> bool: return lang == "ur"
func play_cue(cue_id: String) -> void:
    for ext in ["ogg", "wav"]:
        var vp := "res://assets/audio/voices/%s/%s.%s" % [lang, cue_id, ext]
        if ResourceLoader.exists(vp):
            _voice_p.stream = ResourceLoader.load(vp); AudioRigClass.duck_engine(true); _voice_p.play(); return
