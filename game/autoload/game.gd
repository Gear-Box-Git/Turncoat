extends Node
## Flow and shared references. Scenes register themselves here; nobody reaches
## through the tree to find the player or the city.

enum Mode { STORY, REPLAY, TIME_TRIAL, PRACTICE }

var mode: int = Mode.STORY
var job_id := "" ## MissionDef id
var day_index := 0 ## 0..2
var start_dye: int = Dye.YELLOW
var flask_dye: int = Dye.YELLOW ## what the flask is filled with on setting out
var player: Node3D ## Player
var city: Node3D ## City
var mission: Node ## MissionRunner
var tools: Node ## MissionTools, while a job or the yard is running
var suspicion := Suspicion.new()
var quarter := Quarter.YELLOW ## where the player stands
var raining := false
var wind := 0.3


## Difficulty table: [gentle, standard, sharp]
func tune(key: String) -> float:
	var t: Dictionary = {
		"wet_time": [14.0, 10.0, 8.0], "drain": [0.7, 1.0, 1.2], "notice": [0.6, 1.0, 1.35],
		"warden_speed": [0.88, 1.0, 1.1], "seen_limit": [4.0, 3.0, 3.0], "reaction": [1.4, 1.0, 0.8],
		"slips": [2.0, 0.0, 0.0],
	}
	return t[key][clampi(int(Settings.get_v("difficulty")), 0, 2)]


func goto_scene(path: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred(path)


## Godot 4.7.2 never closes if low-priority work, such as pipelines being compiled,
## is still queued when it shuts its threads down: a thread that has looked and gone
## back to sleep is not asked again (WorkerThreadPool::exit_languages_threads). The
## queue keeps its order, so once a task of our own has run, nothing older waits.
func _exit_tree() -> void:
	WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(OS.delay_msec.bind(0), false, "Last before closing"))
