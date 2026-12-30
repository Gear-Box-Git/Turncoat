extends Node
## Moving sounds and frames as fast as they come, with more games at once than
## the computer has cores: that is what made Godot's mixer crash (signal 11)
## before AudioDirector.wait_for_mixer(). `--fix=off` leaves that out, to show
## that the run can still find the crash. tools/soak/edges.py runs a dozen.
##   ... -s res://tests/soak/soak.gd -- --node=mixer [--fix=off] [--for=40]

var _n := 0
var _for := 40.0
var _t0 := Time.get_ticks_msec()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--for="):
			_for = float(a.trim_prefix("--for="))
		elif a == "--fix=off":
			get_tree().process_frame.disconnect(Audio.wait_for_mixer)
	Audio.air.place = "city"
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	Events.quarter_entered.emit(0)


func _process(_dt: float) -> void:
	_n += 1
	var at := Vector3(sin(_n * 0.1) * 6, 0, cos(_n * 0.1) * 6)
	if _n % 2 == 0:
		Audio.pool.at("step_stone_run", at)
	if _n % 40 == 0:
		Audio.pool.at("voice/folk_a_shout", -at)
	for p in Audio.pool._near:
		if p.playing:
			p.global_position = at
	if Time.get_ticks_msec() - _t0 > _for * 1000.0:
		print("SURVIVED %d frames" % _n)
		get_tree().quit()
