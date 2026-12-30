class_name HudStatus
extends VBoxContainer
## Top right: who the wardens want, the coat meter, and the tools. The meter shows one
## thing at a time: the coat turning, how long it stays wet, or the dye left.

const TURN_TIME := 1.1
const FULL := 0.985

enum Show { COAT, WET, LEFT }

var _wanted: PanelContainer
var _wanted_text: Label
var _chip: DyeSwatch
var _eye: Control
var _name: Label
var _bar: DyeSwatch
var _coat: PanelContainer
var _from := 0
var _to := 0
var _turn := 1.0
var _time := 0.0
var _notice := 0.0
var tools: HudTools
var _box_navy := UiKit.box(UiKit.NAVY, 14, Vector2(24, 12))
var _box_red := UiKit.box(UiKit.RED, 14, Vector2(24, 12))


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 12)
	_wanted = _panel()
	var h := UiKit.hbox(14)
	_wanted.add_child(h)
	_eye = Control.new()
	_eye.custom_minimum_size = Vector2(46, 34)
	_eye.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_eye.draw.connect(_draw_eye)
	h.add_child(_eye)
	_wanted_text = UiKit.label("Wanted: nobody", "Head", false)
	h.add_child(_wanted_text)
	_chip = DyeSwatch.new(0, Vector2(44, 44))
	h.add_child(_chip)
	_coat = _panel()
	var c := UiKit.hbox(18)
	_coat.add_child(c)
	_name = UiKit.label("Coat", "Head", false)
	c.add_child(_name)
	_bar = DyeSwatch.new(0, Vector2(276, 30))
	_bar.ragged = 3.0
	c.add_child(_bar)
	tools = HudTools.new()
	add_child(tools)


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	p.add_theme_stylebox_override("panel", _box_navy)
	add_child(p)
	return p


func turn(from: int, to: int, _mixed := false, _pos := Vector3.ZERO) -> void:
	_from = from
	_to = to
	_turn = 0.0


static func coat_state() -> CoatState:
	if not is_instance_valid(Game.player):
		return null
	var c: Variant = Game.player.get("coat")
	return c if c is CoatState else null


## What the meter shows for a coat: [mode, words, fill].
static func read(c: CoatState) -> Array:
	if c == null or c.dye == Dye.NONE:
		return [Show.COAT, "Coat", 1.0]
	if c.is_wet():
		return [Show.WET, "Still wet", c.wet_fraction()]
	if c.fraction() > FULL:
		return [Show.COAT, "Coat", 1.0]
	return [Show.LEFT, "Dye left", c.fraction()]


## Blinks while the ear is being warned: about to set, or nearly gone.
static func ending(c: CoatState) -> bool:
	if c == null or c.dye == Dye.NONE:
		return false
	return c.wet_left <= CoatCues.DRYING if c.is_wet() else c.fraction() < CoatCues.LOW


static func wanted_words(s: Suspicion) -> String:
	if s != null and s.level == Suspicion.Level.WASHED:
		return "Washed: any coat"
	if s == null or s.wanted_dye < 0:
		return "Wanted: nobody"
	return "Wanted: %s coat" % Dye.label(s.wanted_dye)


func _process(dt: float) -> void:
	if get_tree().paused:
		return
	_time += dt
	_update_wanted()
	_update_coat(dt)
	size = get_combined_minimum_size()
	position = Vector2(get_parent_area_size().x - UiKit.MARGIN - size.x, 36)


func _update_wanted() -> void:
	var s: Suspicion = Game.suspicion
	_wanted_text.text = wanted_words(s)
	_chip.visible = s != null and s.level != Suspicion.Level.WASHED and s.wanted_dye >= 0
	if _chip.visible and _chip.dye != s.wanted_dye:
		_chip.set_dye(s.wanted_dye)
	var c := coat_state()
	var hot := s != null and s.matches(c.dye if c != null else Dye.NONE)
	_wanted.add_theme_stylebox_override("panel", _box_red if hot else _box_navy)
	_notice = 0.0 if s == null or s.level >= Suspicion.Level.WANTED else s.notice
	_eye.visible = _notice > 0.05
	_eye.queue_redraw()


func _update_coat(dt: float) -> void:
	var c := coat_state()
	_turn = minf(1.0, _turn + dt / TURN_TIME)
	if _turn < 1.0:
		_name.text = "Coat"
		_bar.fill = 1.0
		_bar.wet = 1.0
		_bar.turning(_from, _to, _turn)
		return
	var r := read(c)
	_name.text = r[1]
	_bar.fill = r[2]
	_bar.wet = 1.0 if r[0] == Show.WET else 0.0
	var low := ending(c)
	_coat.modulate = Color.WHITE
	_name.modulate = Color.WHITE.lerp(UiKit.YELLOW, 0.5 + 0.5 * sin(_time * 7.0)) if low else Color.WHITE
	_bar.set_dye(c.dye if c != null else Dye.NONE)


## An eye that fills as people grow surer something is off.
func _draw_eye() -> void:
	var c := _eye.size * 0.5
	var w := _eye.size.x * 0.48
	var lid := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		lid.append(c + Vector2(lerpf(-w, w, t), -sin(t * PI) * 15.0))
	for i in 13:
		var t := i / 12.0
		lid.append(c + Vector2(lerpf(w, -w, t), sin(t * PI) * 15.0))
	lid.append(lid[0])
	var col := UiKit.CREAM.lerp(UiKit.YELLOW, clampf(_notice * 1.5, 0.0, 1.0))
	_eye.draw_polyline(lid, col, 3.5, true)
	_eye.draw_circle(c, 4.0 + 8.0 * _notice, col, true, -1, true)
