extends Node
## User settings with defaults, persisted to user://settings.cfg.

signal changed(key: String)

const PATH := "user://settings.cfg"
const DEFAULTS := {
	"difficulty": 1, # 0 gentle, 1 standard, 2 sharp
	"quality": 2, # 0 low .. 3 ultra
	"fullscreen": false, "vsync": true, "render_scale": 1.0, "fov": 70.0,
	"vol_master": 0.9, "vol_music": 0.8, "vol_sfx": 0.9, "vol_voice": 1.0,
	"subtitles": true, "text_scale": 1.0, "patterns_boost": false, "colour_filter": 0,
	"hold_run": true, "hold_slide": true, "shake": 1.0, "timing_assist": 0,
	"invert_y": false, "look_sens": 1.0, "vibration": true, "hud_labels": true,
	"bindings": {},
}
var values := DEFAULTS.duplicate(true)


func _ready() -> void:
	load_file()


func get_v(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


func set_v(key: String, v: Variant) -> void:
	if values.get(key) == v:
		return
	values[key] = v
	changed.emit(key)


func load_file() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return
	for k: String in DEFAULTS:
		var v: Variant = c.get_value("settings", k, DEFAULTS[k])
		if typeof(v) == typeof(DEFAULTS[k]):
			values[k] = v


func save_file() -> void:
	var c := ConfigFile.new()
	for k: String in values:
		c.set_value("settings", k, values[k])
	c.save(PATH)
