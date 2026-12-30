class_name BindButton
extends Button
## A button holding the key cap of one binding.

var action := ""
var dev := 0
var _cap: KeyCap


func _init(a := "", d := 0) -> void:
	action = a
	dev = d
	UiKit.show_focus(self, "Button", "ButtonFocus")
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	accessibility_name = "%s, %s" % [Bindings.row(action)[1], "controller" if dev == Bindings.PAD else "keyboard and mouse"]
	_cap = KeyCap.new()
	_cap.base_size = 28.0
	_cap.set_anchors_preset(Control.PRESET_CENTER)
	add_child(_cap)
	_cap.minimum_size_changed.connect(_fit)
	Settings.changed.connect(func(k: String) -> void:
		if k in ["bindings", "text_scale", "pad_glyphs"]:
			refresh())
	Settings.device_changed.connect(refresh.unbind(1))
	refresh()


func refresh() -> void:
	_cap.fixed_token = Settings.token(action, dev)
	_cap.fixed_device = Settings.Device.KEYBOARD
	if dev == Bindings.PAD:
		_cap.fixed_device = Settings.device if Settings.using_pad() else Settings.pad_family(Input.get_joy_name(Settings.pad_id))
	_cap.refresh()
	_cap.modulate.a = 1.0 if _cap.fixed_token != "" else 0.45
	_fit()


func _fit() -> void:
	var m := _cap.get_minimum_size()
	custom_minimum_size = m + Vector2(28, 20)
	_cap.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
