extends SceneTree
## Saves over and over with a rising count, and says each count once it is
## down. tools/soak/saves.py kills it at any moment and looks at what is left.
##   ... -s res://tests/soak/save_writer.gd -- <folder> [--check]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var save := root.get_node("Save")
	save.dir = args[0]
	save.slot = 0
	save.load_game()
	if "--check" in args:
		print("HAS %d %s" % [int(save.data.played), "lost" if save.lost else ("recovered" if save.recovered_from_backup else "whole")])
		quit()
		return
	var n := int(save.data.played)
	while true:
		n += 1
		save.data.played = float(n)
		## as big as a long game's file, so that a kill often lands inside a write
		save.data.heard = range(n % 7 * 400).map(func(i: int) -> String: return "line_%d_%d" % [n, i])
		if save.save_game():
			print("SAVED %d" % n)
		else:
			print("REFUSED %d" % n)
