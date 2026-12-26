extends Node

const AudioRigClass = preload("res://scripts/AudioRig.gd")
const SAVE_PATH := "user://apex_save.cfg"
const LANGS := ["en", "ur", "hi", "te", "ta"]
const LANG_LABELS := {"en": "ENGLISH", "ur": "اردو (URDU)", "hi": "हिन्दी (HINDI)", "te": "తెలుగు", "ta": "தமிழ்"}

var lang: String = "en"
var lang_chosen: bool = false
var strings: Dictionary = {}
var coins: int = 0
var xp: int = 0
var completed: Dictionary = {}
var _voice_p: AudioStreamPlayer

func _ready() -> void:
    AudioRigClass.ensure_buses()
    _voice_p = AudioStreamPlayer.new(); _voice_p.bus = "UI_Voice"
    _voice_p.finished.connect(func(): AudioRigClass.duck_engine(false))
    add_child(_voice_p)
    _load_save()
    set_language(lang, false)

func _load_save() -> void:
    var cf := ConfigFile.new()
    if cf.load(SAVE_PATH) == OK:
        lang = str(cf.get_value("prefs", "lang", "en"))
        lang_chosen = bool(cf.get_value("prefs", "lang_chosen", false))
        coins = int(cf.get_value("prog", "coins", 0))
        xp = int(cf.get_value("prog", "xp", 0))
        completed = cf.get_value("prog", "completed", {})

func save_all() -> void:
    var cf := ConfigFile.new()
    cf.set_value("prefs", "lang", lang); cf.set_value("prefs", "lang_chosen", lang_chosen)
    cf.set_value("prog", "coins", coins); cf.set_value("prog", "xp", xp); cf.set_value("prog", "completed", completed)
    cf.save(SAVE_PATH)

func set_language(code: String, mark_chosen: bool = true) -> void:
    lang = code if code in LANGS else "en"
    if mark_chosen: lang_chosen = true; save_all()
    var p := "res://localization/%s.json" % lang
    if FileAccess.file_exists(p):
        var parsed = JSON.parse_string(FileAccess.get_file_as_string(p))
        if parsed is Dictionary: strings = parsed

func tr_key(key: String) -> String:
    return str(strings.get(key, key))

func is_rtl() -> bool:
    return lang == "ur"

func play_cue(cue_id: String) -> void:
    for ext in ["ogg", "wav"]:
        var vp := "res://assets/audio/voices/%s/%s.%s" % [lang, cue_id, ext]
        if ResourceLoader.exists(vp):
            _voice_p.stream = ResourceLoader.load(vp)
            AudioRigClass.duck_engine(true); _voice_p.play(); return
