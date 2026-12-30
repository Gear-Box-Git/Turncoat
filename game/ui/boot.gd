class_name Boot
extends UiScreen
## First scene. Saves and settings are already read by now; this only picks up
## anything that went wrong with them and hands over to the title,
## or on a new machine to the first-run page. Started with --measure it measures the computer first.

const NEXT := "res://ui/title.tscn"
const FIRST := "res://ui/first_run.tscn"

const PATIENCE := 1200 ## ms before the wait is explained

var auto := true


func build() -> void:
	can_back = false
	var bg := ColorRect.new()
	bg.color = UiKit.NAVY
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)
	move_child(bg, 0)
	var mid := UiKit.vbox(24)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(mid)
	var l := UiKit.label("Turncoat", "Huge")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(l)
	var bar := DyeSwatch.new(Dye.RED, Vector2(520, 40))
	bar.size_flags_horizontal = SIZE_SHRINK_CENTER
	bar.ragged = 5.0
	mid.add_child(bar)
	var note := UiKit.label("Mixing the dyes. The first start takes a little longer.")
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.modulate.a = 0.0
	mid.add_child(note)
	var began := Time.get_ticks_msec()
	# before anything builds the city or people: see that file
	await FirstShaders.show(self, func(f: float) -> void:
		bar.turning(Dye.RED, Dye.PURPLE, f * 0.7)
		if Time.get_ticks_msec() - began > PATIENCE:
			note.modulate.a = 1.0)
	BenchReport.first_s = (Time.get_ticks_msec() - began) / 1000.0
	if not is_inside_tree():
		return
	if DisplayServer.get_name() != "headless":
		var t := create_tween()
		t.tween_method(func(v: float) -> void: bar.turning(Dye.RED, Dye.PURPLE, v), 0.7, 1.0, 0.25)
		await t.finished
	if auto and get_tree().current_scene == self:
		if Benchmark.asked():
			Benchmark.start.call_deferred(NEXT) # without a window this is still inside _ready
			return
		get_tree().change_scene_to_file.call_deferred(FIRST if FirstRun.needed() else NEXT)


func first() -> Control:
	return null
