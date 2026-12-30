extends Node
## User settings with defaults, persisted to user://settings.cfg. Anything
## unreadable, of the wrong type or out of range falls back to its default.
## Also owns what follows from a setting at once: window, sound buses, the
## input map, and which device the player last touched.

signal changed(key: String)
signal save_failed(reason: String)
signal device_changed(device: int)

enum Device { KEYBOARD, XBOX, PLAYSTATION }

const PATH := "user://settings.cfg"
const VERSION := 2
const MAX_BRACKETS := 1000
const DEFAULTS := {
	"difficulty": 1, # 0 gentle, 1 standard, 2 sharp
	"quality": 2, # 0 low .. 3 ultra
	"fullscreen": false, "vsync": true, "render_scale": 1.0, "fov": 70.0, "brightness": 1.0,
	"vol_master": 0.9, "vol_music": 0.8, "vol_sfx": 0.9, "vol_voice": 1.0,
	"subtitles": true, "text_scale": 1.0, "patterns_boost": false,
	"colour_filter": 0, # 0 off, 1-3 adjust and 4-6 simulate: red-, green-, blue-blind
	"filter_strength": 1.0,
	"hold_run": true, "hold_slide": true, "shake": 1.0,
	"timing_assist": 0, # 0 off, 1 some, 2 plenty
	"invert_y": false, "look_sens": 1.0, "vibration": true, "hud_labels": true, "route_lines": false,
	"pad_glyphs": 0, # 0 automatic, 1 Xbox, 2 PlayStation
	"save_slot": 0,
	"set_up": false, # the first-run page has been seen
	"bindings": {},
}
const KEEP := ["save_slot", "set_up"] ## not choices, so never put back
const RANGES := {
	"difficulty": [0, 2], "quality": [0, 3], "render_scale": [0.5, 1.0], "fov": [55.0, 100.0],
	"brightness": [0.6, 1.5], "vol_master": [0.0, 1.0], "vol_music": [0.0, 1.0],
	"vol_sfx": [0.0, 1.0], "vol_voice": [0.0, 1.0], "text_scale": [1.0, 1.6],
	"colour_filter": [0, 6], "filter_strength": [0.0, 1.0], "shake": [0.0, 1.0],
	"timing_assist": [0, 2], "look_sens": [0.2, 3.0], "pad_glyphs": [0, 2], "save_slot": [0, 2],
}
const BUSES := {"vol_master": "Master", "vol_music": "Music", "vol_sfx": "SFX", "vol_voice": "Voice"}

var path := PATH
var values := DEFAULTS.duplicate(true)
var device: int = Device.KEYBOARD
var pad_id := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_file()
	changed.connect(_apply)
	AudioServer.bus_layout_changed.connect(_apply_volumes)
	Bindings.apply(values.bindings)
	_apply_volumes()
	_apply_display.call_deferred()
	_install_overlays.call_deferred()


## Loaded at run time so that a fault in a screen can never stop the settings.
func _install_overlays() -> void:
	var s: GDScript = load("res://ui/overlays.gd")
	if s != null and s.can_instantiate():
		get_tree().root.add_child(s.new())


func get_v(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


func set_v(key: String, v: Variant) -> void:
	if DEFAULTS.has(key):
		v = clean(key, v)
	if values.get(key) == v:
		return
	values[key] = v
	changed.emit(key)


## `v` made safe for `key`: right type, finite, in range; else the default.
static func clean(key: String, v: Variant) -> Variant:
	var d: Variant = DEFAULTS[key]
	if key == "bindings":
		return Bindings.sanitise(v)
	if d is bool:
		return v if v is bool else d
	if d is int or d is float:
		if not (v is int or v is float) or not is_finite(float(v)):
			return d
		var r: Array = RANGES.get(key, [-INF, INF])
		var f := clampf(float(v), float(r[0]), float(r[1]))
		if d is int:
			return int(f)
		return f
	return v if typeof(v) == typeof(d) else d


func load_file() -> void:
	values = DEFAULTS.duplicate(true)
	var c := _read(path)
	if c == null:
		c = _read(path + ".bak")
	if c == null:
		return
	for k: String in DEFAULTS:
		if c.has_section_key("settings", k):
			values[k] = clean(k, c.get_value("settings", k))


func save_file() -> bool:
	var c := ConfigFile.new()
	c.set_value("meta", "version", VERSION)
	for k: String in values:
		c.set_value("settings", k, values[k])
	if SafeFile.write(path, c.encode_to_text(), func(t: String) -> bool: return _parse(t) != null):
		return true
	save_failed.emit("Your settings could not be saved. Check that the disk is not full or locked.")
	return false


func reset_all(keys: Array = []) -> void:
	for k: String in (DEFAULTS.keys() if keys.is_empty() else keys):
		if not k in KEEP:
			set_v(k, DEFAULTS[k])


func _read(p: String) -> ConfigFile:
	return _parse(SafeFile.read(p))


## ConfigFile text can hold object constructors, so refuse files that try. The
## engine also crashes on brackets nested many thousand deep.
static func _parse(t: String) -> ConfigFile:
	if t == "" or t.contains("Object(") or t.contains("Resource(") \
			or t.count("[") + t.count("{") + t.count("(") > MAX_BRACKETS:
		return null
	var c := ConfigFile.new()
	return c if c.parse(t) == OK and c.has_section("settings") else null


# --- Bindings ----------------------------------------------------------------

func token(action: String, dev: int) -> String:
	return Bindings.token(values.bindings, action, dev)


func bind(action: String, dev: int, tok: String) -> void:
	set_v("bindings", Bindings.with_token(values.bindings, action, dev, tok))


# --- Last used device --------------------------------------------------------

func using_pad() -> bool:
	return device != Device.KEYBOARD


func _input(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventMouseButton:
		_set_device(Device.KEYBOARD)
	elif e is InputEventMouseMotion:
		if e.relative.length() > 3.0:
			_set_device(Device.KEYBOARD)
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		pad_id = e.device
		_set_device(pad_family(Input.get_joy_name(e.device)))


func pad_family(pad_name: String) -> int:
	match int(get_v("pad_glyphs")):
		1: return Device.XBOX
		2: return Device.PLAYSTATION
	var n := pad_name.to_lower()
	for w: String in ["playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "sony"]:
		if n.contains(w):
			return Device.PLAYSTATION
	return Device.XBOX


func _set_device(d: int) -> void:
	if d != device:
		device = d
		device_changed.emit(d)


# --- Effects -----------------------------------------------------------------

func _apply(key: String) -> void:
	if key == "bindings":
		Bindings.apply(values.bindings)
	elif key == "pad_glyphs" and using_pad():
		_set_device(pad_family(Input.get_joy_name(pad_id)))
	elif BUSES.has(key):
		_apply_volumes()
	elif key in ["fullscreen", "vsync", "render_scale", "quality"]:
		_apply_display()


func _apply_volumes() -> void:
	for k: String in BUSES:
		var i := AudioServer.get_bus_index(BUSES[k])
		if i >= 0:
			var v := float(get_v(k))
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
			AudioServer.set_bus_mute(i, v <= 0.001)


func _apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if get_v("fullscreen") else DisplayServer.WINDOW_MODE_WINDOWED
	var have := DisplayServer.window_get_mode()
	if want != have and (want == DisplayServer.WINDOW_MODE_FULLSCREEN or have == DisplayServer.WINDOW_MODE_FULLSCREEN):
		DisplayServer.window_set_mode(want)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if get_v("vsync") else DisplayServer.VSYNC_DISABLED)
	var q := int(get_v("quality"))
	var vp := get_viewport()
	vp.scaling_3d_scale = float(get_v("render_scale"))
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	vp.mesh_lod_threshold = [4.0, 2.0, 1.0, 1.0][q]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 8192][q], true)
