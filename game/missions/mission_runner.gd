class_name MissionRunner
extends Node
## Runs one job: stages, who may be where, which way in was used, safe points,
## the clock, and what is learned at the end. A job is never failed: being
## caught costs the colour and the way back, and the target is still there.
##
##   runner.begin(play, def, day)      runner.resume(checkpoint)
##   runner.stage()  runner.thing(id)  runner.target()  runner.finished

signal stage_begun(index: int)
signal completed(result: Dictionary)

const FORGIVE := 90.0 ## calm seconds until one seen change is forgotten
const LINE := 4.2 ## seconds for a line of conversation

var play: Play
var player: Player
var crowd: Crowd
var city: City
var cast: MissionCast
var zones: Array[MissionZone] = []
var def := {}
var day := {}
var script_of: GDScript
var index := -1
var time := 0.0
var finished := false
var unseen := true
var caught := 0
var things := {} ## id -> MissionThing
var moments := {} ## id -> true
var gates := {} ## "route/condition" -> time it came true
var ways := MissionWays.new(self)
var way := "" ## the way in, known once the main stage is done
var late := false
var calm_until := -1.0 ## guards mind nothing until then
var warned_by := ""
var heard := 0 ## lines overheard in this stage
var flags := {} ## for a def's own script
var flags_node := {} ## moving things a def made
var auto_results := true

var _stage_t := 0.0
var _hold := 0.0
var _holding: MissionThing
var _line_t := 0.0
var _hushed_until := 0.0 ## when to say again why nothing is heard
var _calm := 0.0
var _hidden := 0.0
var _to_go := 0 ## seconds last counted out loud, once the purple is gone
var _speech: Array = []
var _speech_t := 0.0
var _in_hand: Node3D


func begin(p_play: Play, p_def: Dictionary, p_day: Dictionary) -> void:
	play = p_play
	player = play.player
	crowd = play.crowd
	city = play.city
	def = p_def
	day = p_day
	script_of = MissionDef.script_of(def.id)
	Game.mission = self
	cast = MissionCast.new(crowd, city)
	for e: Dictionary in todays("people"):
		cast.add(e)
	for e: Dictionary in todays("parties"):
		cast.add_party(e)
	for e: Dictionary in todays("zones"):
		zones.append(MissionZone.new(e))
	for e: Dictionary in todays("things"):
		add_thing(e)
	Events.change_witnessed.connect(_on_witnessed)
	Events.player_caught.connect(_on_caught)
	Events.player_thrown_out.connect(_on_thrown_out)
	Events.mission_event.connect(_on_event)
	Events.line_cut.connect(ways.cut)
	Events.coat_expired.connect(_on_expired)
	Events.coat_changed.connect(_on_coat)
	if script_of != null and script_of.has_method(&"setup"):
		script_of.call(&"setup", self)


## Entries of the definition that are there today (`days`: [0..2], or always).
func todays(key: String) -> Array:
	return (def.get(key, []) as Array).filter(func(e: Dictionary) -> bool: return Game.day_index in e.get("days", [0, 1, 2]))


func start() -> void:
	speak(def.get("brief", []))
	enter(0)


func _exit_tree() -> void:
	if cast != null:
		cast.close()
	if Game.mission == self:
		Game.mission = null


func add_thing(d: Dictionary) -> MissionThing:
	var t := MissionThing.make(d)
	t.used.connect(_on_used)
	things[d.id] = t
	if d.has("on"):
		var n := cast.person(d.on)
		n.add_child(t)
		t.position = Vector3(0, 1.0, 0)
	else:
		city.add_child(t)
		t.global_position = place(d.at)
	return t


func place(v: Variant) -> Vector3:
	return v if v is Vector3 else city.marker(str(v)).origin


func thing(id: String) -> MissionThing:
	return things.get(id)


func stage() -> Dictionary:
	var s: Array = def.stages
	return s[index] if index >= 0 and index < s.size() else {}


## Where the stage wants you.
func target() -> Vector3:
	var s := stage()
	if s.has("thing"):
		return thing(goal_thing()).global_position
	var at: Variant = s.get("at", player.global_position)
	if at is Array:
		var best := Vector3.INF
		for a: Variant in at:
			var q := place(a)
			if q.distance_to(player.global_position) < best.distance_to(player.global_position):
				best = q
		return best
	return place(at)


func goal_thing() -> String:
	var s := stage()
	return str(s.clock.thing) if late and s.has("clock") else str(s.get("thing", ""))


# --- stages --------------------------------------------------------------------

func enter(i: int, fresh := true) -> void:
	index = i
	_stage_t = 0.0
	_holding = null
	heard = 0
	late = false
	_line_t = 1.0
	if i >= def.stages.size():
		_finish()
		return
	var s := stage()
	for id: String in things:
		var t: MissionThing = things[id]
		if t.data.has("stage"):
			t.enabled = t.data.stage == s.id
		elif t.data.has("from"):
			t.enabled = index >= stage_index(str(t.data.from))
	if script_of != null and script_of.has_method(&"entered"):
		script_of.call(&"entered", self, s.id)
	if fresh:
		speak(s.get("say", []))
	tell_goal()
	save_point()
	stage_begun.emit(index)


func stage_index(id: String) -> int:
	for i in def.stages.size():
		if def.stages[i].id == id:
			return i
	return 999 # "never": something else switches it on


func tell_goal() -> void:
	var s := stage()
	if not s.is_empty():
		Events.objective_changed.emit(s.title, s.clock.text if late and s.has("clock") else s.text)


func pass_stage() -> void:
	var s := stage()
	if s.get("main", false):
		way = ways.best()
	for e: Dictionary in s.get("done", []):
		effect(e)
	Events.mission_event.emit(&"stage_done", {"id": s.id})
	enter(index + 1)


## {say}, {weather, seconds, wind}, {music}, {place}, {event, data}, {calm: seconds}
func effect(e: Dictionary) -> void:
	if e.has("say"):
		speak(e.say)
	if e.has("weather"):
		city.weather.change(e.weather, e.get("seconds", 8.0), e.get("wind", -1.0))
	if e.has("music"):
		Audio.music(e.music)
	if e.has("place"):
		Audio.set_place(e.place)
	if e.has("event"):
		Events.mission_event.emit(StringName(e.event), e.get("data", {}))
	if e.has("calm"):
		calm_until = crowd.now + float(e.calm)


func _physics_process(dt: float) -> void:
	if finished or index < 0 or player == null:
		return
	time += dt
	_stage_t += dt
	cast.tick(dt, player)
	for z in zones:
		z.tick(dt, self)
	ways.watch()
	if _in_hand != null and player.carrying == &"":
		_in_hand.queue_free()
		_in_hand = null
	_forgive(dt)
	_count_down()
	_say_next(dt)
	if script_of != null and script_of.has_method(&"tick"):
		script_of.call(&"tick", self, dt)
	if finished:
		return
	if _holding != null:
		_hold -= dt
		if player.global_position.distance_to(_holding.global_position) > 2.8 or player.is_running():
			_holding = null
			Events.callout.emit(player, "Hold still for a moment", "info", 1.5)
		elif _hold <= 0.0:
			var t := _holding
			_holding = null
			_done_with(t)
		return
	if crowd.hunt.catching() or player.state == &"fallen":
		return
	_tick_stage(stage(), dt)


func _tick_stage(s: Dictionary, dt: float) -> void:
	if s.has("clock") and not late and _stage_t > float(s.clock.seconds):
		late = true
		Events.mission_event.emit(&"sound", {"name": "noon_bell", "pos": target()})
		speak(s.clock.get("say", []))
		if s.clock.has("thing"):
			thing(s.clock.thing).enabled = true
			thing(s.thing).enabled = false
		if script_of.has_method(&"rang"):
			script_of.call(&"rang", self)
		tell_goal()
	match str(s.type):
		"reach":
			if _near(target(), s.get("r", 2.0), s.get("dy", 1.6)):
				pass_stage()
		"wear":
			if player.coat.dye == int(s.dye):
				pass_stage()
		"escape":
			_hidden = 0.0 if _anyone_looking() else _hidden + dt
			if _near(target(), s.get("r", 2.5), s.get("dy", 1.6)):
				if Game.suspicion.level < Suspicion.Level.WANTED:
					pass_stage()
				elif _hidden > 2.5:
					crowd.hunt.give_up()
					Game.suspicion.reset()
		"listen":
			_listen(s, dt)
		"escort":
			var n := cast.person(s.person)
			if n.position.distance_to(place(s.to)) < 2.5 and _near(target(), s.get("r", 3.0), 2.5):
				pass_stage()


func _near(at: Vector3, r: float, dy: float) -> bool:
	var o := at - player.global_position
	return Vector2(o.x, o.z).length() < r and absf(o.y) < dy


func _anyone_looking() -> bool:
	for n in crowd.people:
		if n.sees and crowd.is_hunted_by(n):
			return true
	return false


## Lines are heard one at a time, close by, and only while nobody minds you.
func _listen(s: Dictionary, dt: float) -> void:
	if not _near(target(), s.r, s.get("dy", 6.0)):
		return
	var hunted: bool = Game.suspicion.level >= Suspicion.Level.WANTED
	if hunted or Game.suspicion.notice > 0.7:
		if time >= _hushed_until:
			_hushed_until = time + 6.0
			Events.callout.emit(play.ear if play.ear != null else player, "They stop talking: lose the wardens first" if hunted else "They stop talking: people are staring", "danger", 3.0)
		return
	_line_t -= dt
	if _line_t > 0.0:
		return
	if heard >= s.lines.size():
		pass_stage()
		return
	var l: Array = s.lines[heard]
	heard += 1
	_line_t = LINE
	Events.subtitle.emit(l[0], l[1], LINE - 0.3)
	Events.callout.emit(play.ear if play.ear != null else player, "Overheard %d of %d" % [heard, s.lines.size()], "info", LINE - 0.3)


# --- things ----------------------------------------------------------------------

func _on_used(t: MissionThing) -> void:
	if t.data.has("needs") and not MissionZone.new({"pass": [t.data.needs]}).admits(player, cast):
		speak(t.data.get("refuse", [["Ilo", "Not like this."]]))
		return
	var s := stage()
	var wait: float = t.data.get("seconds", 1.2 if s.get("type", "") == "swap" and t.id in [goal_thing(), str(s.get("or", ""))] else 0.0)
	if wait > 0.0:
		_holding = t
		_hold = wait
	else:
		_done_with(t)


func _done_with(t: MissionThing) -> void:
	ways.mark("used", func(g: Dictionary) -> bool: return g.used == t.id)
	speak(t.data.get("lines", []))
	if t.data.has("passage"):
		_through(t)
	if t.data.has("carry"):
		player.carrying = StringName(t.data.carry)
		_hold_up(t)
		Events.callout.emit(player, "Carrying things, Ilo blends in", "info", 3.0)
	if t.data.get("moment", false) and not moments.has(t.id):
		moments[t.id] = true
		var key := "moment:%s:%s" % [def.id, t.id]
		if not Save.data.heard.has(key):
			Save.data.heard.append(key)
		Events.callout.emit(player, "%s  %d of %d" % [t.data.get("found", "A small thing found"), moments.size(), moment_count()], "gold", 3.0)
	t.finish(not t.data.get("stays", false))
	if t.enabled and (t.id == goal_thing() or t.id == str(stage().get("or", ""))):
		if stage().type in ["take", "swap"]:
			Events.mission_event.emit(&"letter_taken", {})
		pass_stage()


## What is carried, in front of the chest; gone when it is dropped.
func _hold_up(t: MissionThing) -> void:
	if _in_hand != null:
		_in_hand.queue_free()
	_in_hand = KitNode.make(t.data.get("look", "basket"), t.data.get("color", Color.WHITE), 0.72 * float(t.data.get("scale", 1.0)))
	player.add_child(_in_hand)
	_in_hand.position = Vector3(0, 0.86, -0.4)


func moment_count() -> int:
	return todays("things").filter(func(e: Dictionary) -> bool: return e.get("moment", false)).size()


func _through(t: MissionThing) -> void:
	var to := city.marker(t.data.passage)
	Events.mission_event.emit(&"sound", {"name": t.data.get("sound", "door_open"), "pos": t.global_position})
	player.fade.emit(1.0, 0.15)
	player.set_control(false)
	await get_tree().create_timer(0.2, false, true).timeout
	if not is_inside_tree():
		return
	player.warp(to)
	if play.rig != null:
		play.rig.snap()
	player.set_control(true)
	player.fade.emit(0.0, 0.3)


# --- safe points ----------------------------------------------------------------------

func save_point() -> void:
	var at := player.last_safe if player.is_inside_tree() else Transform3D()
	Save.data.checkpoint = {"job": def.id, "day": Game.day_index, "mode": Game.mode, "stage": index, "at": at,
		"coat": player.coat.to_dict(), "suspicion": Game.suspicion.to_dict(), "time": time, "unseen": unseen, "caught": caught,
		"gates": gates.duplicate(), "way": way, "moments": moments.keys(), "carrying": String(player.carrying), "flags": flags.duplicate(),
		"tools": play.tools.to_dict() if play.tools != null else {}, "weather": city.weather.look}
	if Game.mode != Game.Mode.PRACTICE:
		Save.save_game()
	Events.checkpoint.emit(Save.data.checkpoint)


func resume(c: Dictionary) -> void:
	time = c.get("time", 0.0)
	unseen = c.get("unseen", true)
	caught = c.get("caught", 0)
	gates = (c.get("gates", {}) as Dictionary).duplicate()
	way = c.get("way", "")
	flags = (c.get("flags", {}) as Dictionary).duplicate()
	moments.clear()
	for id: String in c.get("moments", []):
		moments[id] = true
	index = clampi(int(c.get("stage", 0)), 0, def.stages.size() - 1)
	for id: String in things:
		var t: MissionThing = things[id]
		t.renew()
		var was_goal: bool = def.stages.slice(0, index).any(func(s: Dictionary) -> bool: return s.get("thing", "") == id)
		if moments.has(id) or was_goal:
			t.finish(not t.data.get("stays", false))
			t.done = true
	player.warp(c.at)
	player.coat.from_dict(c.get("coat", {}))
	player.carrying = StringName(str(c.get("carrying", "")))
	Events.coat_changed.emit(player.coat.dye, player.coat.dye, false, player.global_position)
	Game.suspicion.reset()
	Game.suspicion.seen_changes = int(c.get("suspicion", {}).get("seen", 0))
	crowd.net.forget_all()
	crowd.immune_until = crowd.now + 3.0
	if play.tools != null:
		play.tools.from_dict(c.get("tools", {}))
	if c.get("weather", "") != "" and c.weather != city.weather.look:
		city.weather.change(c.weather, 0.5)
	if play.rig != null:
		play.rig.snap()
	enter(index, false)


# --- things that go wrong ----------------------------------------------------------------

func _on_witnessed(_npc: Node3D, _dye: int) -> void:
	unseen = false
	_calm = 0.0


func _on_caught() -> void:
	caught += 1
	_holding = null
	player.carrying = &""
	crowd.exits[crowd.quarter_here()] = _way_out()


## The nearest way out of the quarter that is a fair walk off.
func _way_out() -> Vector3:
	if def.has("exit"):
		return place(def.exit)
	var best := Vector3.INF
	for m: String in ["yellow_edge", "red_edge", "blue_edge", "green_edge", "edge_yellow", "edge_red", "edge_blue", "edge_green"]:
		var p := place(m)
		var d := p.distance_to(player.global_position)
		if d > 22.0 and d < best.distance_to(player.global_position):
			best = p
	return best


func _on_thrown_out(_pos: Vector3) -> void:
	if play.rig != null:
		play.rig.snap()
	for id: String in things: # what was dropped goes back where it was
		var t: MissionThing = things[id]
		if t.data.has("carry"):
			t.renew()
	speak([[["Ilo", "Clean, at least."], ["Ilo", "Right. Dripping. Again."], ["Ilo", "It is still there. So am I."]][caught % 3]])


func _on_expired(_dye: int) -> void:
	if crowd.sealed_grace() > 0.0 or crowd.is_sealed_room(player.global_position):
		Events.callout.emit(player, "The purple is gone. Five seconds!", "danger", 5.0)
		_to_go = 5


## Each number is a new sign, and each new sign is heard.
func _count_down() -> void:
	if _to_go == 0:
		return
	var left := ceili(crowd.sealed_grace())
	if left == 0 or not crowd.player_sealed or player.coat.dye == Dye.PURPLE:
		_to_go = 0
	elif left < _to_go:
		_to_go = left
		Events.callout.emit(player, ["", "One", "Two", "Three", "Four"][left], "danger", 1.2)


func _on_coat(_from: int, to: int, mixed: bool, _pos: Vector3) -> void:
	if mixed and not Save.data.mixes.has(to):
		Save.data.mixes.append(to)
		Events.callout.emit(player, "New mix: %s" % Dye.label(to), "gold", 3.0)


func _forgive(dt: float) -> void:
	var s := Game.suspicion
	if s.level != Suspicion.Level.CALM:
		_calm = 0.0
		return
	_calm += dt
	if _calm > FORGIVE and s.seen_changes > 0:
		_calm = 0.0
		s.seen_changes -= 1


func _on_event(id: StringName, _data: Dictionary) -> void:
	if finished:
		return
	if id == &"restart_checkpoint":
		resume.call_deferred(Save.data.checkpoint.duplicate(true))
	elif id == &"give_up":
		finished = true
		Events.mission_event.emit(&"job_failed", {})
		Save.data.checkpoint = {}
		Save.save_game()
		play.leave()


# --- talking --------------------------------------------------------------------------------

func speak(lines: Array) -> void:
	_speech.append_array(lines)


func talking() -> bool:
	return not _speech.is_empty() or _speech_t > 0.0


func _say_next(dt: float) -> void:
	_speech_t -= dt
	if _speech_t > 0.0 or _speech.is_empty():
		return
	var l: Array = _speech.pop_front()
	_speech_t = clampf(str(l[1]).length() / 15.0, 1.6, 5.5)
	Events.subtitle.emit(l[0], l[1], _speech_t)


# --- the end ------------------------------------------------------------------------------------

func _finish() -> void:
	finished = true
	var result := MissionScore.note(self)
	if play.ghost != null:
		play.ghost.keep(result.improved.best)
	speak(def.get("closing", []))
	completed.emit(result)
	if auto_results:
		while talking() and is_inside_tree():
			await get_tree().physics_frame
			_say_next(get_physics_process_delta_time())
		if is_inside_tree():
			Results.open(self, result)
