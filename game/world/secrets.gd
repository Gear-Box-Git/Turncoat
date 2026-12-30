class_name Secrets
extends Node
## Places that no job points to. A layout lists their markers under `secrets`. Standing at
## one is remembered in the save as "found_<marker>", for the attic to show; nothing on
## the screen says so.

const REACH := 2.0
const LOOK := 0.25 ## seconds between looks

var places := {} ## marker -> where it is
var _look := 0.0


static func add(city: City, layouts: Array) -> void:
	var n := Secrets.new()
	n.name = "Secrets"
	for l: Dictionary in layouts:
		for id: String in l.get("secrets", []):
			n.places[id] = l.markers[id].pos
	if n.places.is_empty():
		n.free()
		return
	city.add_child(n)


static func key(id: String) -> String:
	return "found_" + id


func _physics_process(dt: float) -> void:
	_look -= dt
	if _look > 0.0:
		return
	_look = LOOK
	if Game.player != null and Game.mode not in [Game.Mode.PRACTICE, Game.Mode.TIME_TRIAL]:
		visit(Game.player.global_position)


## Remembers the place at p, if there is one that was not found before.
func visit(p: Vector3) -> String:
	for id: String in places:
		if p.distance_to(places[id]) < REACH and not Save.data.heard.has(key(id)):
			Save.data.heard.append(key(id))
			Save.save_game()
			Audio.play_ui("mark_on")
			return id
	return ""
