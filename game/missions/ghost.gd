class_name Ghost
extends Node3D
## Your best run on this job and day, running beside you in a time trial.
## Positions four times a second, kept next to the save.

const STEP := 0.25

var player: Player
var path := PackedVector3Array()
var best := PackedVector3Array()
var file := ""
var whole := true ## false once a job was taken up half-way: such a path is not kept
var _t := 0.0
var _at := 0.0
var _figure: CharacterVisual


func setup(p: Player, job: String, day: int) -> void:
	player = p
	top_level = true
	file = Save.dir.path_join("ghost_%d_%s_%d.dat" % [Save.slot, job, day])
	if Game.mode == Game.Mode.TIME_TRIAL and FileAccess.file_exists(file):
		var f := FileAccess.open(file, FileAccess.READ)
		if f != null and f.get_length() < 400000:
			var v: Variant = f.get_var()
			if v is PackedVector3Array:
				best = v
	if best.size() > 2:
		_figure = CharacterVisual.create("ilo", true)
		add_child(_figure)
		for m: Node in _figure.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).transparency = 0.6
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _physics_process(dt: float) -> void:
	if player == null:
		return
	_t -= dt
	if _t <= 0.0:
		_t += STEP
		path.append(player.global_position)
	if _figure == null:
		return
	_at += dt / STEP
	var i := int(_at)
	if i + 1 >= best.size():
		visible = false
		return
	var way := best[i + 1] - best[i]
	global_position = best[i].lerp(best[i + 1], _at - i)
	var flat := Vector3(way.x, 0, way.z)
	if flat.length() > 0.05:
		global_basis = global_basis.slerp(Basis.looking_at(flat), minf(1.0, dt * 10.0)).orthonormalized()
	var speed := flat.length() / STEP
	_figure.play(&"fall" if absf(way.y) > 1.2 else (&"sprint" if speed > 5.6 else (&"jog" if speed > 2.4 else (&"walk" if speed > 0.3 else &"idle"))), 0.2, 1.0)


## Called when a job is done; written only if this run was the best.
func keep(is_best: bool) -> void:
	if not is_best or not whole or path.size() < 3:
		return
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f != null:
		f.store_var(path)
