class_name Laundry
extends Node3D
## Home between jobs. A still room with signs on the things you can use; the
## camera leans a little towards whichever one is selected.

const HOME := "res://hub/laundry.tscn"
const PLAY := "res://missions/play.tscn"
const CAM_AT := Vector3(0.05, 2.0, 5.6)
const LOOK := Vector3(0.05, 1.62, -2.6)
## id, sign, prompt, favourite place for the sign (HudCallouts.spot_rect)
const STATIONS := [
	["yard", "Practice yard", "Go and practise", 8], ["days", "Washing days", "Choose a day", 9],
	["vats", "Pick your starting colour", "Dye your coat", 11], ["map", "Next job", "Choose a job", 8],
	["oda", "Oda", "Talk", 0], ["mixes", "Mixes you have learned", "Look", 2],
	["tools", "Tools", "Look at the tools", 10], ["go", "Set out", "Set out", 12],
]

var room: LaundryRoom
var ui: HubUi
var cam: Camera3D
var _lean := Vector3.ZERO


func _ready() -> void:
	Game.player = null
	Game.mission = null
	Game.raining = false
	Game.suspicion.reset()
	recall()
	var over: bool = Game.mode == Game.Mode.STORY and JobBook.is_done(Game.job_id)
	if over or not JobBook.is_open(JobBook.index_of(Game.job_id)):
		Game.job_id = JobBook.next_id()
		Game.day_index = 0
	add_child(RoomKit.environment(Color("5b93cf"), Color("e9d9bb"), 0.62))
	add_child(RoomKit.sun(Vector3(0.62, -0.85, -0.72), 2.1))
	room = LaundryRoom.new()
	add_child(room)
	cam = Camera3D.new()
	cam.fov = 47.0
	cam.near = 0.1
	add_child(cam)
	cam.look_at_from_position(CAM_AT, LOOK)
	cam.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = HubUi.new()
	ui.hub = self
	layer.add_child(ui)


func _process(dt: float) -> void:
	var to := Vector3.ZERO
	if ui.selected != "" and room.spots.has(ui.selected):
		var s: Vector3 = room.spots[ui.selected]
		to = Vector3(clampf(s.x, -4, 4) * 0.075, (s.y - 1.6) * 0.06, -0.25)
	_lean = _lean.lerp(to, 1.0 - exp(-3.0 * dt))
	cam.look_at_from_position(CAM_AT + _lean, LOOK + _lean * Vector3(2.2, 1.5, 0))


## The coat and flask as they were last filled, from the save.
static func recall() -> void:
	Game.start_dye = Save.data.coat
	Game.flask_dye = Save.data.flask


func fill_flask(d: int) -> void:
	Game.flask_dye = d
	Save.data.flask = d
	room.refresh()
	Events.mission_event.emit(&"ui", {"sound": "dip"})


func dye_coat(d: int) -> void:
	var from := Game.start_dye
	Game.start_dye = d
	Save.data.coat = d
	room.ilo.set_dye(d, from)
	Events.mission_event.emit(&"ui", {"sound": "dip"})


func choose_job(id: String) -> void:
	if id != Game.job_id:
		Game.job_id = id
		Game.day_index = 0
	room.refresh()


func set_out(mode: int) -> void:
	Game.mode = mode
	if mode == Game.Mode.PRACTICE:
		Loading.go(PLAY, "Practice yard", "Nothing here counts. Fall as often as you like.")
		return
	Save.data.checkpoint = {}
	Save.save_game()
	var job := JobBook.find(Game.job_id)
	Loading.go(PLAY, job.title, JobBook.wet_words(job.days[Game.day_index].wet) + ".")
