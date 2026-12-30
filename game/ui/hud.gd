class_name Hud
extends CanvasLayer
## Everything drawn over play. Listens to Events and reads Game.player and
## Game.suspicion; copes with either being missing.

const SPEAKERS := {"warden": "Warden", "oda": "Oda"}

var place: HudPlace
var status: HudStatus
var callouts: HudCallouts
var marks: HudMarks
var stares: HudStares
var subtitles: HudSubtitles
var prompts: PromptBar
var root: Control
var _bottom: VBoxContainer


func _init() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	root = Control.new()
	root.theme = UiKit.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	marks = HudMarks.new()
	stares = HudStares.new()
	callouts = HudCallouts.new()
	for c: Control in [marks, stares, callouts]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(c)
	marks.callouts = callouts
	place = HudPlace.new()
	root.add_child(place)
	status = HudStatus.new()
	root.add_child(status)
	_bottom = UiKit.vbox(14)
	_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.alignment = BoxContainer.ALIGNMENT_END
	_bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bottom.offset_bottom = -34
	root.add_child(_bottom)
	subtitles = HudSubtitles.new()
	_bottom.add_child(subtitles)
	prompts = PromptBar.new()
	prompts.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bottom.add_child(prompts)

	Events.prompt.connect(prompts.set_actions)
	Events.objective_changed.connect(place.objective)
	Events.quarter_entered.connect(place.quarter)
	Events.callout.connect(callouts.add)
	Events.cloth_marked.connect(marks.mark)
	Events.subtitle.connect(func(who: String, text: String, s: float) -> void: subtitles.say(who, text, s))
	Events.bark.connect(_bark)
	Events.rumour_heard.connect(func(npc: Node3D, _d: int) -> void: stares.whisper(npc))
	Events.coat_changed.connect(status.turn)
	Events.change_witnessed.connect(func(npc: Node3D, _d: int) -> void: callouts.add(npc, "Has seen you change", "danger", 3.5))


func _process(_dt: float) -> void:
	var paused := get_tree().paused
	root.visible = not paused
	if paused:
		return
	prompts.max_width = root.size.x - 240.0
	subtitles.max_width = minf(1300.0, root.size.x - 300.0)
	callouts.blocked = [place.get_global_rect().grow(8), status.get_global_rect().grow(8)] as Array[Rect2]
	if prompts.visible:
		callouts.blocked.append(prompts.get_global_rect().grow(8))
	if subtitles.showing():
		callouts.blocked.append(subtitles.get_global_rect())


func _unhandled_input(e: InputEvent) -> void:
	if not get_tree().paused and InputMap.has_action("pause") and e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		PauseMenu.open(self)


## Switching to another window must not leave Ilo standing about to be caught.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_wait_for_player.call_deferred() # the tree takes no new nodes while it tells everybody


func _wait_for_player() -> void:
	if _somebody_plays():
		PauseMenu.open(self)


func _somebody_plays() -> bool:
	return is_inside_tree() and not get_tree().paused and not is_instance_valid(Loading.instance) and UiScreen.modal == null \
			and is_instance_valid(Game.player) and Game.player.get(&"driver") is HumanDriver \
			and not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--shot"))


func _bark(npc: Node3D, text: String, kind: String) -> void:
	if text == "":
		return
	if kind == "shout":
		callouts.add(npc, "“%s”" % text, "danger", 3.0)
	elif kind == "whisper":
		stares.whisper(npc)
	subtitles.say(speaker(npc), text, 1.6 + text.length() * 0.055, npc, kind == "talk")


static func speaker(npc: Node3D) -> String:
	if not is_instance_valid(npc):
		return ""
	for k: String in ["display_name", "person_name"]:
		var n: Variant = npc.get(k)
		if n is String and n != "":
			return n
	for g: String in SPEAKERS:
		if npc.is_in_group(g):
			return SPEAKERS[g]
	return "Local"


## Screen position of a world point. Off-screen points come back on the edge
## of `inside`. Returns [position, on_screen].
static func project(cam: Camera3D, p: Vector3, inside: Rect2) -> Array:
	var local := cam.global_transform.affine_inverse() * p
	var mid := inside.get_center()
	if local.z < -0.05:
		var s := cam.unproject_position(p)
		if inside.has_point(s):
			return [s, true]
		return [edge(mid, s - mid, inside), false]
	var d := Vector2(local.x, -local.y * 0.3 + 0.4 * absf(local.z))
	return [edge(mid, d if d.length() > 0.001 else Vector2.DOWN, inside), false]


static func edge(mid: Vector2, dir: Vector2, r: Rect2) -> Vector2:
	if dir.length() < 0.001:
		return mid
	var k := INF
	if absf(dir.x) > 0.0001:
		k = minf(k, r.size.x * 0.5 / absf(dir.x))
	if absf(dir.y) > 0.0001:
		k = minf(k, r.size.y * 0.5 / absf(dir.y))
	return mid + dir * k


## Where the head or label point of a thing is.
static func anchor(n: Node3D) -> Vector3:
	if n.has_meta("callout_offset"):
		return n.global_transform * (n.get_meta("callout_offset") as Vector3)
	var dims: Variant = n.get("size")
	if n.is_in_group("cloth") and dims is Vector2: ## origin is the top edge
		return n.global_transform * Vector3(0.0, -dims.y * 0.5, 0.0)
	if n is CharacterBody3D:
		return n.global_position + Vector3.UP * 1.85
	return n.global_position
