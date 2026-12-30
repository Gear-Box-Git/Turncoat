class_name Coach
extends Node
## Says the right thing at the right moment and then keeps quiet: prompts for
## what is in reach, and each lesson once or twice, not again.

const EVERY := 0.12
const TIMES := 2 ## how often a lesson is shown over the whole game

var runner: MissionRunner
var player: Player
var city: City
var mark: Node3D ## stands where the stage wants you
var _t := 0.0
var _shown := []
var _told := {}
var _mark_for := -1
var _first: FirstSteps ## only in the first minute of a new game


func setup(r: MissionRunner, p: Player, c: City) -> void:
	runner = r
	player = p
	city = c
	mark = Node3D.new()
	mark.name = "Mark"
	add_child(mark)
	if FirstSteps.wanted(r):
		_first = FirstSteps.new(p)
	if r != null:
		r.stage_begun.connect(func(_i: int) -> void: _mark_for = -1)


func _physics_process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or player == null:
		return
	_t = EVERY
	if _first != null:
		_first.tick(EVERY)
		if runner.index > 0:
			_first.finish()
		if _first.over():
			_first = null
	_prompts()
	_goal()
	_lessons()


## Only what works right now.
func _prompts() -> void:
	var out := []
	var use := player.interact_target()
	if use.kind == "interact":
		var n: Node3D = use.node
		out.append(["interact", n.data.get("text", "Use") if n is MissionThing else "Use"])
	elif use.kind == "cut" and _first == null and player.state == &"ground" and player.speed() < 2.0:
		out.append(["interact", "Cut the line"])
	if runner != null and runner.stage().get("type", "") == "scout" and runner.scout.high_and_still() and not player.looking_closer:
		out.append(["hold:look_closer", "Look closer"])
	match player.state:
		&"swing":
			out.append(["jump", "Let fly"])
		&"hang":
			out.append(["jump", "Climb up"])
			out.append(["let_go", "Drop"])
		&"climb":
			out.append(["let_go", "Drop"])
		&"banner":
			out.append(["jump", "Leap off"])
	if runner != null and out.size() < 2:
		for z in runner.zones:
			if z.inside and not z.bowed and z.d.pass.any(func(e: Dictionary) -> bool: return e.get("bow", false)):
				out.append(["let_go", "Bow"])
	if _first != null and out.is_empty():
		out = _first.prompt()
	if out != _shown:
		_shown = out
		Events.prompt.emit(out)


func _goal() -> void:
	if runner == null or runner.finished or _dye_first():
		return
	mark.global_position = runner.target() + Vector3.UP * 0.4
	if _mark_for != runner.index:
		_mark_for = runner.index
		Events.callout.emit(mark, "", "gold", 0.0)
	var d := mark.global_position.distance_to(player.global_position)
	var words := str(runner.stage().get("hint", ""))
	if words == "" or (runner.stage().type == "scout" and runner.scout.high_and_still()):
		return
	## from far away or up high the target is pointed out, up close it is not needed
	if d < 26.0 or player.looking_closer:
		Events.callout.emit(mark, words, "gold", 0.6)


## In the first minute the wet sheet comes before the goal: until Ilo has run
## through it, it is the only thing pointed out.
func _dye_first() -> bool:
	if _first == null or player.coat.dye != Dye.NONE:
		return false
	var goal := runner.target()
	var best: Cloth = null # of the sheets here, the one on the way
	for s: Cloth in city.cloths():
		if s.wet and s.kind == "sheet" and s.size.x > 1.2 and s.centre().distance_to(player.global_position) < 8.0 \
				and (best == null or s.centre().distance_to(goal) < best.centre().distance_to(goal)):
			best = s
	if best == null:
		return false
	Events.callout.emit(best, "Wet %s: run through it" % Dye.label(best.dye), "gold", 0.6)
	return true


func tell(id: String, node: Node3D, text: String, kind := "info", seconds := 3.5) -> void:
	if _told.has(id):
		return
	var key := "lesson:" + id
	var n := 0
	for h: String in Save.data.heard:
		if h.begins_with(key):
			n += 1
	_told[id] = true
	if n >= TIMES:
		return
	Save.data.heard.append("%s:%d" % [key, n])
	if node == player and runner != null:
		runner.signs.say(text, kind, seconds)
	else:
		Events.callout.emit(node, text, kind, seconds)


func _lessons() -> void:
	var c := player.coat
	if runner != null and (runner.talking() or runner.signs.busy()) and Game.suspicion.level < Suspicion.Level.WANTED:
		return # one thing at a time
	if _first != null:
		if c.dye != Dye.NONE and Quarter.dye(Quarter.at(player.global_position)) == c.dye:
			tell("belong", player, "%s coat, %s quarter: now you belong" % [Dye.label(c.dye).capitalize(), Dye.label(c.dye)], "gold", 4.0)
		return
	for s: Cloth in player.near(&"cloth"):
		if s.wet and s.dye != c.dye and s.kind == "sheet" and s.size.x > 1.2 and s.centre().distance_to(player.global_position) < 9.0:
			tell("wet", s, "Wet %s: run through it" % Dye.label(s.dye), "gold")
			if c.is_wet() and c.dye in Dye.PRIMARIES and s.dye != c.dye and s.dye in Dye.PRIMARIES:
				if not Save.data.mixes.has(Dye.mix(c.dye, s.dye)): # what comes of it is for Ilo to find out
					tell("mix", s, "Ilo is still dripping %s. What would this do?" % Dye.label(c.dye), "gold")
			break
	if player.state == &"ground":
		for l: SwingLine in player.near(&"swing_line"):
			if l.point(0.5).y - player.global_position.y > 2.2 and player.global_position.y > 5.0:
				tell("line", player, "Sprint off the edge and hold jump to catch the line")
				break
	var s := Game.suspicion
	if s.level == Suspicion.Level.WANTED and s.matches(c.dye):
		tell("wanted", player, "They hunt the %s coat. Stop wearing it" % Dye.label(c.dye), "danger", 4.5)
	if s.level == Suspicion.Level.NOTICED:
		tell("notice", player, "People stare. Walk, or be the right colour")
	if c.dye != Dye.NONE and not c.is_wet() and c.fraction() < 0.25:
		tell("fade", player, "The dye is running out", "danger")
	if Game.raining and c.dye != Dye.NONE and c.wax_left <= 0.0:
		tell("rain", player, "Rain washes the dye out", "danger")
	if player.is_blending() and player.carrying == &"":
		tell("blend", player, "In company nobody looks twice")
