extends Control
# Starts the game. Looks for a newer version first, installs it, and falls back to the last good one if an update misbehaves.
const DIR := "user://packs"
var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://build.json"))
var bar := 0.0
var msg := "Lighting the fire"
var skip := false
var F: Font = load("res://fonts/b6.woff2")
var FS: Font = load("res://fonts/slab.woff2")
var btn: Button
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); DirAccess.make_dir_recursive_absolute(DIR)
	btn = Button.new(); btn.text = "Play now, update later"; btn.visible = false; btn.add_theme_font_override("font", F); btn.add_theme_font_size_override("font_size", 24); btn.pressed.connect(func(): skip = true); add_child(btn)
	var st := state(); var cur := int(info.content); var pick := int(st.get("good", 0))
	if int(st.get("shell", 0)) != int(info.shell): st = {shell = info.shell, good = 0, bad = [], trying = 0}; pick = 0; _clean([])
	if int(st.get("trying", 0)) > 0:       # last start never confirmed itself: that update is bad
		if int(st.get("tries", 0)) >= 2: st.bad.append(int(st.trying)); st.trying = 0; st.tries = 0
		else: pick = int(st.trying); st.tries = int(st.get("tries", 0)) + 1
	if pick <= cur or not FileAccess.file_exists("%s/%d.pck" % [DIR, pick]): pick = 0
	put(st)
	if not OS.get_cmdline_user_args().has("--no-update") and not OS.has_feature("editor"):
		var got := await check(maxi(cur, pick), st); if got > 0: pick = got; st = state()
	if pick > 0:
		if ProjectSettings.load_resource_pack("%s/%d.pck" % [DIR, pick], true): _clean([pick, int(st.get("good", 0))])
		else: st.bad.append(pick); st.trying = 0; put(st)
	msg = "Loading"; btn.visible = false; await get_tree().process_frame; await get_tree().process_frame
	get_tree().change_scene_to_file("res://game/main.tscn")
static func state() -> Dictionary:
	var p := DIR + "/state.json"; if not FileAccess.file_exists(p): return {shell = 0, good = 0, bad = [], trying = 0}
	var j = JSON.parse_string(FileAccess.get_file_as_string(p)); return j if typeof(j) == TYPE_DICTIONARY and j.has("bad") else {shell = 0, good = 0, bad = [], trying = 0}
static func put(d: Dictionary) -> void: var f := FileAccess.open(DIR + "/state.json", FileAccess.WRITE); if f: f.store_string(JSON.stringify(d)); f.close()
static func confirm() -> void:             # called by the game once it has run happily
	var s := state(); if int(s.get("trying", 0)) > 0: s.good = s.trying; s.trying = 0; s.tries = 0; put(s)
func _clean(keep: Array) -> void:
	for f in DirAccess.get_files_at(DIR): if f.ends_with(".pck") and not keep.has(int(f.get_basename())): DirAccess.remove_absolute(DIR + "/" + f)
func fetch(url: String, to := "", secs := 6.0) -> Array:
	var h := HTTPRequest.new(); h.use_threads = true; h.timeout = secs; if to != "": h.download_file = to
	add_child(h); var done := []; h.request_completed.connect(func(r, c, _h, b): done.append([r, c, b])); if h.request(url, ["Cache-Control: no-cache"]) != OK: h.queue_free(); return [1, 0, PackedByteArray()]
	while done.is_empty():
		if to != "" and h.get_body_size() > 0: bar = float(h.get_downloaded_bytes()) / h.get_body_size(); msg = "Updating  %.1f of %.1f MB" % [h.get_downloaded_bytes() / 1048576.0, h.get_body_size() / 1048576.0]
		if skip: h.cancel_request(); h.queue_free(); return [2, 0, PackedByteArray()]
		await get_tree().process_frame
	h.queue_free(); return done[0]
func check(have: int, st: Dictionary) -> int:
	msg = "Checking for updates"; var r := await fetch("https://github.com/%s/releases/latest/download/version.json" % info.repo)
	if r[0] != 0 or r[1] != 200: return 0
	var v = JSON.parse_string(r[2].get_string_from_utf8()); if typeof(v) != TYPE_DICTIONARY: return 0
	if int(v.get("shell", 0)) > int(info.shell) and v.has("apk"): await full(v); return 0
	var n := int(v.get("content", 0)); if n <= have or int(v.get("shell", 0)) != int(info.shell) or st.bad.has(n) or not v.has("pck"): return 0
	btn.visible = true; var tmp := DIR + "/new.part"; r = await fetch(v.pck, tmp, 0.0); btn.visible = false
	if r[0] != 0 or r[1] != 200 or FileAccess.get_sha256(tmp) != String(v.sha256): DirAccess.remove_absolute(tmp); return 0
	DirAccess.rename_absolute(tmp, "%s/%d.pck" % [DIR, n]); var s := state(); s.trying = n; s.tries = 1; put(s); return n
func full(v: Dictionary) -> void:           # new engine version: Android asks for one tap
	btn.visible = true; var p := "user://update.apk"; msg = "New version found"
	if not (FileAccess.file_exists(p) and FileAccess.get_sha256(p) == String(v.apk_sha256)):
		var r := await fetch(v.apk, p, 0.0); if r[0] != 0 or r[1] != 200 or FileAccess.get_sha256(p) != String(v.apk_sha256): DirAccess.remove_absolute(p); btn.visible = false; return
	msg = "Tap Install to finish the update"; install(ProjectSettings.globalize_path(p)); var t := 0.0
	while not skip and t < 60.0: await get_tree().process_frame; t += get_process_delta_time()
	btn.visible = false
static func install(path: String) -> void:
	if OS.get_name() != "Android": return
	var rt = Engine.get_singleton("AndroidRuntime"); var act = rt.getActivity(); var FileJ = JavaClassWrapper.wrap("java.io.File"); var FP = JavaClassWrapper.wrap("androidx.core.content.FileProvider"); var I = JavaClassWrapper.wrap("android.content.Intent")
	var uri = FP.getUriForFile(act, String(act.getPackageName()) + ".fileprovider", FileJ.File(path)); var i = I.Intent("android.intent.action.VIEW"); i.setDataAndType(uri, "application/vnd.android.package-archive"); i.addFlags(1 | 268435456); act.startActivity(i)
func _process(_d: float) -> void: queue_redraw(); btn.position = Vector2((size.x - btn.size.x) * .5, size.y * .8)
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.055, .05, .045)); var c := size * .5; var w := FS.get_string_size("Firebox", 0, -1, 110).x; draw_string(FS, c + Vector2(-w * .5, -20), "Firebox", 0, -1, 110, Color(.95, .91, .81)); w = F.get_string_size(msg, 0, -1, 26).x; draw_string(F, c + Vector2(-w * .5, 50), msg, 0, -1, 26, Color(.95, .91, .81, .65)); draw_rect(Rect2(c.x - 170, c.y + 78, 340, 6), Color(1, 1, 1, .12)); draw_rect(Rect2(c.x - 170, c.y + 78, 340 * bar, 6), Color(.96, .42, .14))
