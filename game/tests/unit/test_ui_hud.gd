extends TestCase
## The HUD: safe with nothing there, right words, signs that keep apart.

class Wearer extends Node3D:
	var coat := CoatState.new()
	var looking_closer := false

var hud: Hud
var _player: Node3D
var _susp: Suspicion


func _enter_tree() -> void:
	_player = Game.player
	_susp = Game.suspicion


func _exit_tree() -> void:
	Game.player = _player
	Game.suspicion = _susp
	Settings.set_v("text_scale", 1.0)
	Settings._set_device(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func test_survives_nothing() -> void:
	Game.player = null
	Game.suspicion = null
	hud = load("res://ui/hud.tscn").instantiate()
	add_child(hud)
	await _frames(3)
	Events.bark.emit(null, "Hello", "shout")
	Events.callout.emit(null, "Over there", "gold", 1.0)
	Events.prompt.emit([["interact"], 3, ["nothing_like_this", "Odd"]])
	Events.subtitle.emit("", "Rain", 1.0)
	Events.cloth_marked.emit(null, true)
	Events.coat_changed.emit(1, 3, false, Vector3.ZERO)
	await _frames(3)
	eq(HudStatus.wanted_words(null), "Wanted: nobody", "calm")
	check(hud.prompts.visible, "still draws prompts")
	Events.prompt.emit([])
	check(not hud.prompts.visible, "cleared")


func test_freed_things_let_go() -> void:
	hud = load("res://ui/hud.tscn").instantiate()
	add_child(hud)
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(0, 0, -5)
	Events.callout.emit(n, "Here", "info", 0.0)
	Events.cloth_marked.emit(n, true)
	Events.bark.emit(n, "Psst", "whisper")
	await _frames(3)
	eq(hud.callouts.signs.size(), 1, "one sign per thing")
	n.free()
	await _frames(3)
	eq(hud.callouts.signs.size(), 0, "gone with it")
	eq(hud.marks.marked.size(), 0, "unmarked")


func test_wanted_words() -> void:
	var s := Suspicion.new()
	s.raise(Dye.BLUE)
	eq(HudStatus.wanted_words(s), "Wanted: blue coat", "blue")
	s.level = Suspicion.Level.WASHED
	eq(HudStatus.wanted_words(s), "Washed: any coat", "washed")


func test_meter_modes() -> void:
	var c := CoatState.new()
	eq(HudStatus.read(c)[1], "Coat", "undyed")
	c.touch(Dye.RED)
	c.tick(4.0, CoatState.Pace.RUN)
	eq(HudStatus.read(c)[1], "Still wet", "wet")
	near(HudStatus.read(c)[2], 0.6, 0.01, "six of ten seconds")
	c.tick(6.0, CoatState.Pace.RUN)
	eq(HudStatus.read(c)[1], "Dye left", "dry")
	c.set_dry(Dye.YELLOW)
	eq(HudStatus.read(c)[1], "Coat", "fresh from the vat")


func test_meter_shows_both_colours_while_turning() -> void:
	var w := Wearer.new()
	add_child(w)
	Game.player = w
	hud = load("res://ui/hud.tscn").instantiate()
	add_child(hud)
	w.coat.touch(Dye.RED)
	Events.coat_changed.emit(Dye.YELLOW, Dye.RED, false, Vector3.ZERO)
	await _frames(2)
	eq([hud.status._bar.dye, hud.status._bar.to_dye], [Dye.YELLOW, Dye.RED], "both")
	eq(hud.status._name.text, "Coat", "name")


func test_glyphs_follow_device_and_remap() -> void:
	var D := Settings.Device
	eq(KeyCap.pieces("jump", D.XBOX, {}), ["A"], "xbox")
	eq(KeyCap.pieces("jump", D.PLAYSTATION, {}), [&"cross"], "ps")
	eq(KeyCap.pieces("jump", D.KEYBOARD, {}), ["Space"], "keys")
	eq(KeyCap.pieces("hold:slide", D.XBOX, {}), ["Hold LT"], "hold")
	eq(KeyCap.pieces("run+jump", D.XBOX, {}), ["RT + A"], "both")
	eq(KeyCap.pieces("run+jump", D.PLAYSTATION, {}), ["R2 + ", &"cross"], "both ps")
	eq(KeyCap.pieces("walk", D.XBOX, {}), ["Left stick, gently"], "stick")
	eq(KeyCap.pieces("move", D.KEYBOARD, {}), ["W A S D"], "move keys")
	eq(KeyCap.pieces("jump", D.KEYBOARD, {"jump": ["key:74", "joy:0"]}), ["J"], "remapped")
	var e := InputEventJoypadButton.new()
	e.pressed = true
	Settings._input(e)
	check(Settings.using_pad(), "pad noticed")
	Settings._input(InputEventKey.new())
	check(not Settings.using_pad(), "keyboard noticed")


func test_signs_never_overlap_or_leave() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for size: Vector2 in [Vector2(1920, 1080), Vector2(2520, 1080)]:
		var inside := Rect2(Vector2.ZERO, size).grow(-26)
		var fixed: Array[Rect2] = [Rect2(40, 36, 700, 160), Rect2(size.x - 600, 36, 560, 160), Rect2(500, size.y - 120, 900, 90)]
		for round_ in 60:
			var use: Array[HudCallouts.Sign] = []
			for i in 6:
				var s := HudCallouts.Sign.new()
				s.panel = PanelContainer.new()
				s.panel.size = Vector2(rng.randf_range(120, 640), rng.randf_range(56, 150))
				s.dot = Vector2(rng.randf_range(26, size.x - 26), rng.randf_range(26, size.y - 26))
				s.shown = true
				use.append(s)
			HudCallouts.arrange(use, inside, fixed)
			var solid := fixed.duplicate()
			var shown := 0
			for s in use:
				if s.shown:
					shown += 1
					check(inside.grow(0.5).encloses(s.want), "on screen")
					for t: Rect2 in solid:
						check(not s.want.intersects(t), "apart")
					solid.append(s.want)
				s.panel.free()
			check(shown >= 4, "most find room")


func test_off_screen_things_go_to_the_edge() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	await _frames(1)
	var size := get_viewport().get_visible_rect().size
	var inside := Rect2(Vector2.ZERO, size).grow(-26)
	var ahead := Hud.project(cam, Vector3(0, 0, -5), inside)
	check(ahead[1], "ahead is on screen")
	for p: Vector3 in [Vector3(50, 0, -5), Vector3(-50, 0, -5), Vector3(0, 0, 9), Vector3(4, 0, 9), Vector3(0, 90, -5)]:
		var r := Hud.project(cam, p, inside)
		check(not r[1] and inside.grow(1.0).has_point(r[0]), "%s sits on the edge, %s" % [p, r[0]])
	check(Hud.project(cam, Vector3(50, 0, 5), inside)[0].x > size.x * 0.5, "behind right is right")
	check(Hud.project(cam, Vector3(-50, 0, 5), inside)[0].x < size.x * 0.5, "behind left is left")


func test_large_text_fits() -> void:
	Settings.set_v("text_scale", 2.0)
	hud = load("res://ui/hud.tscn").instantiate()
	add_child(hud)
	Events.objective_changed.emit("The long line across every garden", "Get across before the washing is taken in, and do not let the neighbours see")
	Events.prompt.emit([["hold:slide", "Slide down the banner"], ["run+jump", "Leap through before the red dries"], ["let_go", "Let go"], ["walk", "Walk with them"]])
	Events.subtitle.emit("Oda", "A sentence that goes on for quite some time so that it has to be broken over at least two lines at this size.", 9.0)
	var s := Suspicion.new()
	s.raise(Dye.PURPLE)
	Game.suspicion = s
	await _frames(5)
	var page := hud.root.get_global_rect()
	for c: Control in [hud.place, hud.status, hud.prompts, hud.subtitles]:
		check(page.grow(1).encloses(c.get_global_rect()), "%s inside, %s" % [c.get_class(), c.get_global_rect()])
	check(not hud.place.get_global_rect().intersects(hud.status.get_global_rect()), "corners apart")
	check(not hud.subtitles.get_global_rect().intersects(hud.prompts.get_global_rect()), "subtitles above prompts")


func test_laundry_signs_all_reachable_and_apart() -> void:
	var kept: Dictionary = Save.data.duplicate(true)
	Save.data.jobs["first_wash"] = {"best": {}, "unseen": false, "routes": [], "done": true}
	Save.data.mixes = [Dye.GREEN] # somebody who has been at it a while has every sign
	Save.data.tools = ["flask"]
	var hub: Laundry = load("res://hub/laundry.tscn").instantiate()
	add_child(hub)
	for scale: float in [1.0, 1.6, 2.0]:
		Settings.set_v("text_scale", scale)
		await _frames(6)
		var seen := {}
		var at: Control = hub.ui.first()
		for i in Laundry.STATIONS.size():
			seen[at] = true
			at = at.find_valid_focus_neighbor(SIDE_RIGHT)
		eq(seen.size(), Laundry.STATIONS.size(), "right walks them all")
		var signs := hub.ui._signs
		for i in signs.size():
			check(hub.ui.get_global_rect().encloses(signs[i].want), "%s on screen x%.1f" % [signs[i].text, scale])
			for k in i:
				check(not signs[i].want.intersects(signs[k].want), "%s and %s apart x%.1f" % [signs[i].text, signs[k].text, scale])
	hub.dye_coat(Dye.RED)
	eq(Game.start_dye, Dye.RED, "dyed")
	hub.choose_job(JobBook.all()[1].id)
	eq(Game.job_id, JobBook.all()[1].id, "job chosen")
	eq(Game.day_index, 0, "day starts over")
	Save.data = kept


func test_a_knot_of_whispers_is_one_sign() -> void:
	var row: Array[Vector2] = []
	for i in 6:
		row.append(Vector2(100 + i * 40, 300))
	eq(HudStares.apart(row, HudStares.KNOT), [0, 3] as Array[int], "a row of six heads")
	eq(HudStares.apart([Vector2(100, 100), Vector2(900, 100), Vector2(110, 110)] as Array[Vector2], HudStares.KNOT), [0, 1] as Array[int], "two knots, two signs")
	eq(HudStares.apart([] as Array[Vector2], HudStares.KNOT), [] as Array[int], "nobody")


class Thrower extends Node3D:
	var gesture := &""
	var attention := 0.0


## What the ear is warned of, the eye is too.
func test_a_raised_bucket_and_boots_behind_are_drawn() -> void:
	var s := HudStares.new()
	add_child(s)
	var t := Thrower.new()
	add_child(t)
	t.add_to_group("npc")
	await _frames(2)
	check(not s.raising(t), "nothing yet")
	t.gesture = &"throw"
	await _frames(2)
	check(s.raising(t), "a pail while the arm is up")
	t.gesture = &""
	await _frames(2)
	check(s.raising(t), "and long enough to be seen")
	s._process(1.0)
	check(not s.raising(t), "then gone")
	t.gesture = &"throw"
	await _frames(2)
	check(s.raising(t), "again for the next bucket")
	var w := Warden.new()
	w.set_process(false)
	w.set_physics_process(false)
	add_child(w)
	w.state = Warden.State.CHASE
	w.sees = false
	check(HudStares.behind(w, w.global_position + Vector3(0, 0, 12)), "close behind")
	check(not HudStares.behind(w, w.global_position + Vector3(0, 0, 30)), "too far to matter")
	w.sees = true
	check(not HudStares.behind(w, w.global_position + Vector3(0, 0, 12)), "the red arrow says that already")
	w.sees = false
	w.state = Warden.State.PATROL
	check(not HudStares.behind(w, w.global_position + Vector3(0, 0, 12)), "only a chase")
	for n: Node in [s, t, w]:
		n.queue_free()
	await _frames(2)


func test_the_meter_blinks_when_the_ear_is_warned() -> void:
	var c := CoatState.new()
	check(not HudStatus.ending(c), "no dye to lose")
	c.touch(Dye.RED)
	check(not HudStatus.ending(c), "fresh")
	c.wet_left = CoatCues.DRYING - 0.1
	check(HudStatus.ending(c), "about to set")
	c.set_dry(Dye.RED)
	check(not HudStatus.ending(c), "dry and full")
	c.dye_left *= CoatCues.LOW - 0.02
	check(HudStatus.ending(c), "nearly gone")


func test_one_gold_sign_at_a_time() -> void:
	hud = load("res://ui/hud.tscn").instantiate()
	add_child(hud)
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var at: Array[Node3D] = []
	for i in 3:
		var n := Node3D.new()
		n.position = Vector3(i * 3 - 3, 0, -10)
		add_child(n)
		at.append(n)
	hud.callouts.add(at[0], "The goal", "gold", 0.6)
	hud.callouts.add(at[1], "Danger", "danger", 3.0)
	await _frames(2)
	check(hud.callouts._find(at[0]).shown and hud.callouts._find(at[1]).shown, "a goal and a danger go together")
	hud.callouts.add(at[2], "A lesson", "gold", 3.0)
	hud.callouts.add(at[0], "The goal", "gold", 0.6)
	await _frames(2)
	eq([hud.callouts._find(at[0]).shown, hud.callouts._find(at[2]).shown], [false, true], "the lesson goes first")
	hud.callouts.add(at[2], "")
	await _frames(2)
	check(hud.callouts._find(at[0]).shown, "then the goal is back")
	at[0].position.x = 200.0
	at[2].position.x = 200.0
	hud.callouts.add(at[0], "The goal", "gold", 0.6)
	hud.callouts.add(at[2], "A lesson", "gold", 3.0)
	await _frames(2)
	eq([hud.callouts._find(at[0]).shown, hud.callouts._find(at[2]).shown], [true, false], "out of view, only the goal points the way")
	for n in at:
		n.queue_free()
	cam.queue_free()
	hud.queue_free()
	await _frames(2)


func test_signs_and_lines_are_used_again() -> void:
	hud = load("res://ui/hud.tscn").instantiate()
	add_child(hud)
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var n := Node3D.new()
	n.position.z = -10.0
	add_child(n)
	hud.callouts.add(n, "One", "gold", 3.0)
	await _frames(2)
	var panel: Control = hud.callouts.signs[0].panel
	hud.callouts.add(n, "")
	check(not panel.visible, "put away")
	hud.callouts.add(n, "Two", "danger", 3.0)
	await _frames(2)
	eq([hud.callouts.signs[0].panel, hud.callouts.signs[0].label.text, panel.visible], [panel, "Two", true], "the same panel, new words")
	hud.subtitles.say("Oda", "word ".repeat(60), 2.0)
	await _frames(2)
	var l: HudSubtitles.Line = hud.subtitles.lines[0]
	var tall := l.size.y
	hud.subtitles._process(2.1)
	check(not hud.subtitles.showing() and not l.visible, "over")
	hud.subtitles.say("", "Short", 2.0, n)
	await _frames(2)
	eq(hud.subtitles.lines, [l] as Array[HudSubtitles.Line], "the same line")
	check(l.size.y < tall and l.size.x < 400.0, "no larger than its new words: %s" % l.size)
	check(not l._who.visible, "and no old name")
	for i in 5:
		hud.subtitles.say("Oda", "Line %d" % i, 2.0, n)
	eq([hud.subtitles.lines.size(), hud.subtitles.lines[-1]._text.text, hud.subtitles.get_child(-1)], [HudSubtitles.MOST, "Line 4", hud.subtitles.lines[-1]], "never more than two, the newest below")
	n.queue_free()
	cam.queue_free()
	hud.queue_free()
	await _frames(2)


func test_eyes_are_drawn_only_when_there_is_something_to_see() -> void:
	var s := HudStares.new()
	add_child(s)
	var draws := [0]
	s.draw.connect(func() -> void: draws[0] += 1)
	var t := Thrower.new()
	add_child(t)
	t.add_to_group("npc")
	await _frames(3)
	draws[0] = 0
	await _frames(5)
	eq(draws[0], 0, "nobody stares")
	t.attention = 0.5
	await _frames(4)
	check(draws[0] >= 2 and s._shown.has(t), "somebody does")
	t.free() # gone between two frames
	await _frames(3)
	draws[0] = 0
	await _frames(5)
	eq([draws[0], s._shown.size()], [0, 0], "wiped away and quiet again")
	s.queue_free()
