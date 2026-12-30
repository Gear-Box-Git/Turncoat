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
		look = KitNode.make(data.look, data.get("color", Color.WHITE), data.get("scale", 1.0))
		add_child(look)
		look.rotation.y = deg_to_rad(data.get("yaw", 0.0))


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
	if hide_it and look != null and not data.get("again", false):
		look.visible = false


func renew() -> void:
	done = false
	taken = false
	if look != null:
		look.visible = true
