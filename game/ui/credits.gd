class_name Credits
extends UiScreen
## Rolls the credits. The text is CREDITS.md, packed as credits.json by
## `godot --headless --path game -s res://ui/pack_credits.gd`.

const PACKED := "res://assets/ui/credits.json"
const SPEED := 70.0

var _scroll: ScrollContainer
var _at := 0.0
var _hold := 1.5


func _init() -> void:
	scrim = 0.85


func build() -> void:
	var v := UiKit.vbox(16)
	body.add_child(v)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.focus_mode = FOCUS_ALL
	v.add_child(UiKit.grow(_scroll))
	var list := UiKit.vbox(14)
	_scroll.add_child(UiKit.grow(list, true, false))
	_gap(list, 300)
	for l: Array in lines(text()):
		var lab := UiKit.label(l[1], l[0])
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(lab)
	_gap(list, 700)
	v.add_child(footer([["scroll", "Wind on or back"], ["ui_cancel", "Back"]]))


func _gap(list: Control, h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	list.add_child(c)


static func text() -> String:
	if ResourceLoader.exists(PACKED):
		var j: Variant = load(PACKED)
		if j is JSON and j.data is Dictionary:
			return str(j.data.get("text", ""))
	return "# Turncoat\n\nMade with Godot Engine."


## Markdown to [[label style, text], ...]: headings, table rows, paragraphs.
static func lines(md: String) -> Array:
	var out: Array = [["Huge", "Turncoat"]]
	var header := true
	for raw in md.split("\n"):
		var s := raw.strip_edges().replace("`", "").replace("**", "")
		if s == "":
			continue
		if s.begins_with("#"):
			out.append(["Title", s.lstrip("# ")])
			header = true
		elif s.begins_with("|"):
			if s.replace("|", "").replace("-", "").replace(":", "").strip_edges() == "":
				header = false
				continue
			if header:
				continue
			var cells := s.trim_prefix("|").trim_suffix("|").split("|")
			out.append(["Gold", cells[0].strip_edges()])
			for i in range(1, cells.size()):
				if cells[i].strip_edges() != "":
					out.append(["Body" if i == 1 else "Small", cells[i].strip_edges()])
		else:
			out.append(["Body", s.trim_prefix("- ")])
	return out


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	var wind := Input.get_axis("ui_up", "ui_down")
	if absf(wind) > 0.2:
		_at += wind * 700.0 * dt
		_hold = 0.8
	elif _hold > 0.0:
		_hold -= dt
	else:
		_at += SPEED * dt
	_at = clampf(_at, 0.0, maxf(0.0, _scroll.get_v_scroll_bar().max_value - _scroll.size.y))
	_scroll.scroll_vertical = int(_at)
