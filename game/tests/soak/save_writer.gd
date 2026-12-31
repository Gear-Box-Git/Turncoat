extends Node
## Saves over and over with a rising count, and says each count once it is
## down. tools/soak/edges.py kills it at any moment and looks at what is left.
##   ... -s res://tests/soak/soak.gd -- --node=save_writer <folder> [--check]


func _ready() -> void:
	_go.call_deferred()


func _go() -> void:
	await get_tree().process_frame
	var args := OS.get_cmdline_user_args()
	Save.dir = Array(args).filter(func(a: String) -> bool: return not a.begins_with("--"))[0]
	Save.slot = 0
	Save.load_game()
	if "--check" in args:
		print("HAS %d %s" % [int(Save.data.played), "lost" if Save.lost else ("recovered" if Save.recovered_from_backup else "whole")])
		get_tree().quit()
		return
	var n := int(Save.data.played)
	while true:
		n += 1
		Save.data.played = float(n)
		## as big as a long game's file, so that a kill often lands inside a write
		Save.data.heard = range(n % 7 * 400).map(func(i: int) -> String: return "line_%d_%d" % [n, i])
		if Save.save_game():
			print("SAVED %d" % n)
		else:
			print("REFUSED %d" % n)
