extends Node

signal update_found(ver: String, notes: String, url: String)
const GUARD_VER_URL := "https://stellararenapromobile.syedmohammedali1412.workers.dev/version"
const CURRENT_CODE := 1
var _req: HTTPRequest

func _ready() -> void:
    _req = HTTPRequest.new(); _req.timeout = 4.0; add_child(_req)
    _req.request_completed.connect(_on_done)
    _req.request(GUARD_VER_URL, ["User-Agent: ApexDrive3D/1.0"])

func _on_done(result: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray) -> void:
    if result != HTTPRequest.RESULT_SUCCESS or code != 200: return
    var parsed = JSON.parse_string(body.get_string_from_utf8())
    if parsed is Dictionary and int(parsed.get("latest_code", 0)) > CURRENT_CODE:
        var url: String = str(parsed.get("download_url", ""))
        if url.begins_with("https://"):
            update_found.emit(str(parsed.get("latest_version", "NEW")), str(parsed.get("changelog", "")), url)
