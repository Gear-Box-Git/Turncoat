class_name Coach
extends Node
## Says the right thing at the right moment and then keeps quiet: prompts for
## what is in reach, and each lesson once or twice, not again.

const EVERY := 0.12
const TIMES := 2 ## how often a lesson is shown over the whole game

var runner: MissionRunner
var yard: PracticeYard
var player: Player
var city: City
var mark: Node3D ## stands where the stage wants you
var _on_line := Node3D.new() ## where the swing lesson points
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
	add_child(_on_line)
	if FirstSteps.wanted(r):
		_first = FirstSteps.new(p)
	Events.player_thrown_out.connect(_thrown_out)
	if r != null:
		r.stage_begun.connect(func(_i: int) -> void: _mark_for = -1)


func _physics_process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or player == null:
		return
	_t = EVERY
	if _first != null:
		_first.tick(EVERY)
		if runner != null and runner.index > 0:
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
	if _first == null and runner != null and runner.stage().get("type", "") == "scout" and runner.scout.high_and_still() and not player.looking_closer:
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
	elif out.size() < 2 and _flask_helps():
		out.append(["tool_flask", "Splash of %s" % Dye.label((Game.tools as MissionTools).flask)])
	elif yard != null:
		out = yard.prompt() + (out if player.state != &"ground" else [])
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
	if _first == null and runner.on_the_way():
		words = "Up here" if words == "" else "%s: up here" % words
	if words == "" or (runner.stage().type == "scout" and runner.scout.high_and_still()):
		return
	## from far away or up high the target is pointed out, up close it is not needed
	if d < (45.0 if _first != null else 26.0) or player.looking_closer: # the first goal of all is named from the start
		Events.callout.emit(mark, words, "gold", 0.6)


## In the first minute the wet sheet comes before the goal: until Ilo has run
## through it, it is the only thing pointed out.
func _dye_first() -> bool:
	if _first == null or runner == null or player.coat.dye != Dye.NONE:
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


## How often: `times` over the whole game, once a job.
func tell(id: String, node: Node3D, text: String, kind := "info", seconds := 3.5, times := TIMES) -> void:
	if _told.has(id):
		return
	var key := "lesson:" + id
	var n := 0
	for h: String in Save.data.heard:
		if h.begins_with(key):
			n += 1
	_told[id] = true
	if n >= times:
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
		_belong(c)
		return
	if yard == null: # the yard points these out itself
		_cloth_lesson(c)
		_line_lesson()
	_belong(c)
	var s := Game.suspicion
	if s.level == Suspicion.Level.WANTED and s.matches(c.dye):
		tell("wanted", player, "They hunt the %s coat. Out of sight, then change it" % Dye.label(c.dye), "danger", 4.5)
	if s.level == Suspicion.Level.NOTICED:
		tell("notice", player, "People stare. Walk, or be the right colour")
	if c.dye != Dye.NONE and not c.is_wet() and c.fraction() < 0.25:
		tell("fade", player, "The dye is running out", "danger")
	if Game.raining and c.dye != Dye.NONE and c.wax_left <= 0.0:
		tell("rain", player, "Rain washes the dye out", "danger")
	if player.is_blending() and player.carrying == &"":
		tell("blend", player, "In company nobody looks twice")


## The closest wet sheet that would change the coat, and only one in plain view.
func _cloth_lesson(c: CoatState) -> void:
	var best: Cloth = null
	var least := 9.0
	var here := Quarter.dye(Quarter.at(player.global_position))
	var mixing := c.is_wet() and c.dye in Dye.PRIMARIES
	for s: Cloth in player.near(&"cloth"):
		var d := s.centre().distance_to(player.global_position)
		var helps := s.dye != c.dye and (s.dye == here or (mixing and s.dye in Dye.PRIMARIES)) # any other colour stands out here
		var turns := Dye.mix(c.dye, s.dye) if mixing and s.dye in Dye.PRIMARIES else s.dye
		helps = helps and turns != Game.suspicion.wanted_dye # nor the coat they are after
		if helps and s.wet and s.kind == "sheet" and s.size.x > 1.2 and d < least:
			least = d
			best = s
	if best == null or not in_view(best.centre()):
		return
	if best.dye == here:
		tell("wet", best, "Wet %s: run through it" % Dye.label(best.dye), "gold")
	if mixing and best.dye in Dye.PRIMARIES and not Save.data.mixes.has(Dye.mix(c.dye, best.dye)): # what comes of it is for Ilo to find out
		tell("mix", best, "Ilo is still dripping %s. What would this do?" % Dye.label(c.dye), "gold")


func _line_lesson() -> void:
	if player.state != &"ground" or player.global_position.y < 5.0:
		return
	for l: SwingLine in player.near(&"swing_line"):
		if l.point(0.5).y - player.global_position.y > 2.2 and drop_under(l.point(0.5)) > 5.0 and in_view(l.point(0.5)):
			_on_line.global_position = l.point(0.5)
			tell("line", _on_line, "Run off the edge and hold jump to swing")
			return


func in_view(at: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam == null or (cam.is_position_in_frustum(at) and not cam.is_position_behind(at))


## Metres of air below a point.
func drop_under(at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 30.0, 1)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	return at.y - (hit.position as Vector3).y if hit else 30.0


## The first time in each colour: what it is good for.
func _belong(c: CoatState) -> void:
	if c.dye == Dye.NONE:
		return
	var words := "In %s you belong in the %s quarter" % [Dye.label(c.dye), Dye.label(c.dye)]
	match c.dye:
		Dye.ORANGE: words = "Orange coat: messengers may run anywhere"
		Dye.PURPLE: words = "Purple coat: sealed doors open for you"
	tell("coat%d" % c.dye, player, words, "gold", 4.0, 1)


## One splash is easy to forget. The key for it is shown while it would help:
## no dye left to speak of, or the coat they are after.
func _flask_helps() -> bool:
	var t := Game.tools as MissionTools
	if runner == null or not is_instance_valid(t) or not t.owned("flask") or t.left.flask < 1:
		return false
	var c := player.coat
	if t.flask == c.dye:
		return false
	return (c.dye != Dye.NONE and not c.is_wet() and c.fraction() < CoatCues.LOW) \
			or (Game.suspicion.level == Suspicion.Level.WANTED and Game.suspicion.matches(c.dye) and t.flask != Game.suspicion.wanted_dye)


## Being caught is not the end, though it looks like it the first time.
func _thrown_out(_at: Vector3) -> void:
	if runner != null:
		tell("caught", player, "They have forgotten you. Dye your coat and go back in", "gold", 5.0)
