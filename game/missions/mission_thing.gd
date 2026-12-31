class_name MissionThing
extends Area3D
## Something Ilo can use: a letter to take, a hatch to climb through, a person
## to hand a note to. Sits on the interact layer; the runner listens to `used`.
##
## Built from a dictionary:
##   id, at (marker or Vector3), look (kit piece or ""), text (what the button
##   says), yaw, scale, color
##   on      person id to travel with (then `at` is ignored)
##   passage marker to come out at: the screen fades and Ilo is through
##   carry   item name: picked up in the hands, so Ilo blends in
##   lines   [[who, text], ...] said when used
##   done    effects when used (see MissionRunner.effect)
##   from    stage index or id from which it can be used; `stage`: only then
##   needs   {dye?, carry?, blend?}: otherwise it cannot be used, and `refuse` is said
##   fits    true: the button only shows while the coat is the one it needs
##   moment  true for an optional extra that is counted
##   again   true if it can be used more than once
##   stand   marker where a bot should stand
##   seconds held still while using it
##   after   kit piece it turns into once used, such as a bell with a sock in it
##   hangs   true: it stays exactly at `at`. Anything else comes to rest on what
##           is under it, see settle()
##   pin     metres in front of the nearest wall at which it lies flat against it
##   upright true: it does not lean with a roof

signal used(thing: MissionThing)

var id := ""
var data := {}
var enabled := true
var done := false
var taken := false: ## in Ilo's hands, so not lying here as well
	set(v):
		taken = v
		if look != null and data.get("again", false):
			look.visible = not v
var look: Node3D
var _then: Node3D ## what it looks like once used


static func make(d: Dictionary) -> MissionThing:
	var t := MissionThing.new()
	t.data = d
	t.id = d.id
	t.name = d.id
	return t


func _ready() -> void:
	collision_layer = 1 << 5
	collision_mask = 0
	monitoring = false
	var c := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = data.get("reach", 0.45)
	c.shape = s
	add_child(c)
	if str(data.get("look", "")) != "":
		look = _piece(data.look)
	if data.has("after"):
		_then = _piece(data.after)
		_then.visible = false


func _piece(kind: String) -> Node3D:
	var n := KitNode.make(kind, data.get("color", Color.WHITE), data.get("scale", 1.0))
	add_child(n)
	n.rotation.y = deg_to_rad(data.get("yaw", 0.0))
	return n


## Down on to whatever is under it, tilted with a roof, or flat against a wall:
## nothing hangs in the air because somebody guessed a height.
func settle() -> void:
	if look == null or data.has("on") or data.get("hangs", false):
		return
	var space := get_world_3d().direct_space_state
	if data.has("pin"):
		var wall := wall_by(space, global_position)
		if not wall.is_empty():
			global_transform = Transform3D(Basis.looking_at(-wall.normal), wall.position + wall.normal * float(data.pin))
			look.rotation.y = 0.0
		return
	var floor_ := floor_under(space, global_position)
	if floor_.is_empty():
		return
	if data.get("upright", false):
		global_position = floor_.position
		return
	global_position = floor_.position + floor_.normal * (0.06 if floor_.normal.y < 0.97 else 0.0) # tiles are rounder than their roof
	for n: Node3D in [look, _then]:
		if n != null:
			n.basis = tilt(floor_.normal) * Basis(Vector3.UP, deg_to_rad(data.get("yaw", 0.0)))


static func floor_under(space: PhysicsDirectSpaceState3D, at: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.25, at + Vector3.DOWN * 3.0, 1))


static func wall_by(space: PhysicsDirectSpaceState3D, at: Vector3) -> Dictionary:
	var best := {}
	for i in 8:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8.0) * 1.5, 1))
		if not hit.is_empty() and absf(hit.normal.y) < 0.1 and (best.is_empty() or at.distance_to(hit.position) < at.distance_to(best.position) - 0.01):
			best = hit
	return best


static func tilt(normal: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, normal)) if normal.y > 0.5 else Basis.IDENTITY


func can_interact(player: Node3D) -> bool:
	return enabled and not done and not taken and (not data.get("fits", false) or (player as Player).coat.dye == int(data.needs.dye))


## Nice to have: what the job needs comes before it, see Player.interact_target().
func extra() -> bool:
	return data.get("moment", false)


func interact(_player: Node3D) -> void:
	if enabled and not done and not taken:
		used.emit(self)


## Gone for good, or until the last safe point is loaded.
func finish(hide_it := true) -> void:
	done = not data.get("again", false)
	if look != null and not data.get("again", false) and (hide_it or _then != null):
		look.visible = false
	if _then != null:
		_then.visible = true


func renew() -> void:
	done = false
	taken = false
	if look != null:
		look.visible = true
	if _then != null:
		_then.visible = false
