class_name HudTools
extends PanelContainer
## Under the coat meter: what is left of Oda's tools, and the button for each.
## Reads Game.tools (MissionTools) and shows nothing without one.

const IDS := ["flask", "hook", "wax"]

var _row := UiKit.hbox(26)
var _items := {} ## id -> {box, icon, count, last}
var _wax: ColorRect


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_END
	add_theme_stylebox_override("panel", UiKit.box(UiKit.NAVY, 14, Vector2(20, 10)))
	add_child(_row)
	for id: String in IDS:
		var h := UiKit.hbox(8)
		var cap := KeyCap.new("tool_" + id)
		cap.base_size = 24.0
		var icon := ToolIcon.new(id)
		var n := UiKit.label("", "Strong", false)
		for c: Control in [cap, icon, n]:
			h.add_child(c)
		_row.add_child(h)
		_items[id] = {"box": h, "icon": icon, "count": n, "last": []}
	_wax = ColorRect.new()
	_wax.color = UiKit.YELLOW
	_wax.top_level = false
	_items.wax.icon.add_child(_wax)
	visible = false


func _process(_dt: float) -> void:
	var t := Game.tools as MissionTools
	var any := false
	if is_instance_valid(t):
		for id: String in IDS:
			any = _show(id, t) or any
	visible = any


func _show(id: String, t: MissionTools) -> bool:
	var it: Dictionary = _items[id]
	var own := t.owned(id)
	it.box.visible = own
	if not own:
		return false
	var n := int(t.left[id])
	var wax := wax_left() if id == "wax" else 0.0
	## the hook is out, or the coat is waxed: in use, so lit up
	var busy := wax > 0.0 or (id == "hook" and is_instance_valid(t.player) and t.player.line_reach > 0.0)
	var now := [n, t.flask, busy]
	if it.last != now:
		it.last = now
		it.count.text = str(n)
		it.count.theme_type_variation = "Gold" if busy else "Strong"
		it.icon.show_state(t.flask, n > 0 or busy)
		it.box.modulate.a = 1.0 if n > 0 or busy else 0.55
	if id == "wax":
		_wax.visible = busy
		_wax.position = Vector2(0, it.icon.size.y + 1)
		_wax.size = Vector2(it.icon.size.x * wax, 4)
	return true


static func wax_left() -> float:
	var c := HudStatus.coat_state()
	return 0.0 if c == null else c.wax_left / CoatState.WAX_TIME
