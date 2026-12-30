class_name DyeSwatch
extends Control
## A bar or chip painted with a dye and its pattern. See swatch.gdshader.

var dye := 0: set = set_dye
var to_dye := 0
var split := 0.0
var fill := 1.0
var wet := 0.0
var ragged := 0.0
var radius := 14.0
var border := 4.0
var _mat := ShaderMaterial.new()


func _init(d := 0, min_size := Vector2(44, 44)) -> void:
	_mat.shader = preload("res://ui/shaders/swatch.gdshader")
	material = _mat
	custom_minimum_size = min_size
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	dye = d
	to_dye = d


func _ready() -> void:
	resized.connect(refresh)
	Settings.changed.connect(func(k: String) -> void:
		if k == "patterns_boost":
			refresh())
	refresh()


func set_dye(d: int) -> void:
	dye = clampi(d, 0, 6)
	to_dye = dye
	split = 0.0
	refresh()


## Part-way from one dye to another.
func turning(from: int, to: int, amount: float) -> void:
	dye = from
	to_dye = to
	split = clampf(amount, 0.0, 1.0)
	refresh()


func refresh() -> void:
	var boost: bool = Settings.get_v("patterns_boost")
	_mat.set_shader_parameter("size", size)
	_mat.set_shader_parameter("radius", radius)
	_mat.set_shader_parameter("border", border)
	_mat.set_shader_parameter("border_color", UiKit.CREAM)
	_mat.set_shader_parameter("track", UiKit.TRACK)
	_mat.set_shader_parameter("col_a", Dye.color(dye))
	_mat.set_shader_parameter("col_b", Dye.color(to_dye))
	_mat.set_shader_parameter("pat_a", dye)
	_mat.set_shader_parameter("pat_b", to_dye)
	_mat.set_shader_parameter("split", split)
	_mat.set_shader_parameter("fill", fill)
	_mat.set_shader_parameter("wet", wet)
	_mat.set_shader_parameter("ragged", ragged)
	_mat.set_shader_parameter("cell", clampf(size.y * 0.62, 14.0, 26.0))
	_mat.set_shader_parameter("ink", 1.0 if boost else 0.4)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
