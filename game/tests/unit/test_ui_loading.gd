extends TestCase
## The loading cloth: it moves, it tells no lies, and builders on threads leave
## nothing behind however they are left.

static var _lock := Mutex.new()
static var _inside := 0
static var _most := 0
static var _runs := 0
static var _gate := true


func _enter_tree() -> void:
	Loading.Builder.on_thread = true # only for makers that leave the renderer alone: see there
	_most = 0
	_runs = 0


func _exit_tree() -> void:
	_gate = true
	Loading.Builder.on_thread = DisplayServer.get_name() != "headless"
	Loading.maker = City.build
	get_tree().paused = false
	if is_instance_valid(Loading.instance):
		Loading.instance.queue_free()
	Loading.instance = null


static func slow(_day: Dictionary) -> Node:
	_lock.lock()
	_inside += 1
	_runs += 1
	_most = maxi(_most, _inside)
	_lock.unlock()
	OS.delay_msec(80)
	_lock.lock()
	_inside -= 1
	_lock.unlock()
	return Node3D.new()


static func slow_city(_day: Dictionary) -> Node:
	OS.delay_msec(300)
	return City.new()


static func gated(_day: Dictionary) -> Node:
	while not _gate:
		OS.delay_msec(1)
	return Node3D.new()


static func broken(_day: Dictionary) -> Node:
	return null


func _until(what: Callable, limit := 2500) -> bool:
	for i in limit:
		if what.call():
			return true
		OS.delay_msec(1) # threads run in real time, frames here do not
		await get_tree().process_frame
	return false


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func test_bar_creeps_but_never_arrives_early() -> void:
	for told: float in [0.0, 0.15, 0.2, 0.55, 0.65, 0.85, 0.95]:
		var at := told
		var next := 1.0
		for m: float in Loading.MARKS:
			if m > told:
				next = m
				break
		for i in 60 * 20:
			var to := Loading._step(at, told, 1.0 / 60.0)
			if to < at:
				check(false, "went back from %f at %f" % [at, told])
				return
			if i < 60:
				check(to > at, "moves in the first second after %.2f" % told)
			at = to
		check(at < next, "%.2f: creeps to %f, short of %.2f" % [told, at, next])
	var v := 0.4
	eq(Loading._step(v, 0.2, 0.1) >= v, true, "a late report does not pull it back")
	for i in 60:
		v = Loading._step(v, 1.0, 1.0 / 60.0)
	eq(v, 1.0, "and it arrives when told so")


func test_city_is_built_beside_the_cloth() -> void:
	var l := Loading.begin("Somewhere")
	Loading.progress(0.2)
	Loading.maker = slow_city
	var got: Array = []
	var ask := func() -> void: got.append(await Loading.city(TitleCity.DAY, self))
	ask.call()
	eq(got.size(), 0, "does not hold up whoever asks")
	var seen := 0
	var moved := 0
	var worst := 0
	var last := l.shown
	var t := Time.get_ticks_usec()
	while got.is_empty() and seen < 5000:
		await get_tree().process_frame
		var n := Time.get_ticks_usec()
		if Loading.Builder.busy() and Loading.Builder.line[0].at_work():
			worst = maxi(worst, n - t)
		t = n
		seen += 1
		moved += int(l.shown > last)
		check(l.shown >= last and l.shown < 0.55, "bar at %f" % l.shown)
		last = l.shown
	check(moved > 10, "the bar moved in %d of %d frames" % [moved, seen])
	check(worst < 200000, "longest frame while building: %d ms" % (worst / 1000))
	check(got.size() == 1 and got[0] is City, "a city")
	check(not Loading.Builder.busy(), "builder done")
	if got.size() == 1 and got[0] is City:
		var c: City = got[0]
		c.free()


func test_no_screen_no_waiting() -> void:
	var got: Array = []
	var ask := func() -> void: got.append(await Loading.city(TitleCity.DAY, self))
	ask.call()
	check(got.size() == 1 and got[0] is City, "at once")
	if got.size() == 1:
		got[0].free()


func test_builders_take_turns() -> void:
	var before := _orphans()
	var all: Array[Loading.Builder] = []
	for i in 3:
		all.append(Loading.Builder.begin(slow, {}))
	check(await _until(func() -> bool: return not Loading.Builder.busy()), "all done")
	eq(_most, 1, "one at a time")
	eq(_runs, 3, "each ran")
	for b in all:
		var n := b.take()
		check(n is Node3D, "made")
		n.free()
	for i in 3:
		await get_tree().process_frame
	eq(_orphans(), before, "nothing left")


func test_abandoned_at_any_moment() -> void:
	var before := _orphans()
	for when in 4: # at once, while it waits its turn, at work, when finished
		var b := Loading.Builder.begin(slow, {})
		var id := b.get_instance_id()
		match when:
			1:
				await get_tree().process_frame
				await get_tree().process_frame
			2:
				check(await _until(func() -> bool: return b.at_work()), "at work")
			3:
				check(await _until(func() -> bool: return b.over), "finished")
		var t0 := Time.get_ticks_msec()
		b.abandon()
		check(Time.get_ticks_msec() - t0 < 40, "leaves at once (%d)" % when)
		check(await _until(func() -> bool: return not is_instance_id_valid(id)), "goes (%d)" % when)
		check(not Loading.Builder.busy(), "not busy (%d)" % when)
	eq(_runs, 2, "no build for somebody gone")
	eq(_orphans(), before, "nothing left")


func test_closing_the_game_joins_the_thread() -> void:
	var before := _orphans()
	var b := Loading.Builder.begin(slow, {})
	check(await _until(func() -> bool: return b.at_work()), "at work")
	b.get_parent().remove_child(b) # as the tree does on closing; free() alone refuses while the thread is in it
	check(not Loading.Builder.busy() and Loading.Builder.stuck.is_empty(), "joined")
	b.free()
	eq(_orphans(), before, "nothing left")


func test_a_failed_build_is_reported() -> void:
	var b := Loading.Builder.begin(broken, {})
	await b.finished
	check(b.take() == null, "nothing made")
	check(not Loading.Builder.busy(), "and the next may start")


## Leaving for the title or trying again while the city is still being built.
func test_a_job_left_while_its_city_is_built() -> void:
	for freed: bool in [false, true]: # taken out as a change of scene does, and freed outright
		var before := _orphans()
		Loading.begin("Somewhere")
		Loading.maker = slow_city
		var p := Play.new()
		p.cfg = {"job": "first_wash", "quiet": true}
		add_child(p)
		check(await _until(func() -> bool: return Loading.Builder.busy() and Loading.Builder.line[0].at_work()), "building")
		check(not p.ready_to_play and p.city == null, "not ready yet")
		var b: Loading.Builder = Loading.Builder.line[0]
		var id := b.get_instance_id()
		if freed:
			p.free()
		else:
			remove_child(p)
			p.queue_free()
		check(await _until(func() -> bool: return not is_instance_id_valid(id)), "the builder goes")
		for i in 5:
			await get_tree().process_frame
		check(not Loading.Builder.busy(), "the next may start")
		eq(_orphans(), before, "no city left over")


func test_play_waits_for_the_builder() -> void:
	_gate = false
	var b := Loading.Builder.begin(gated, {})
	Loading.go(Loading.PLAY, "Somewhere")
	var l := Loading.instance
	check(await _until(func() -> bool: return b.at_work() and l.target >= Loading.READ), "files are read")
	var at := l.shown
	for i in 60:
		await get_tree().process_frame
	check(get_tree().paused, "the scene is not changed yet: that would let the game run again")
	check(l.shown > at, "and the bar moves meanwhile")
	Loading._trip += 1 # called off, so that the test's scene stays
	_gate = true
	check(await _until(func() -> bool: return b.over), "builder done")
	b.take().free()


func test_a_new_trip_does_not_use_a_cloth_on_its_way_out() -> void:
	var old := Loading.begin("One")
	Loading.done()
	Loading.go(Loading.HUB, "Two")
	check(Loading.instance != old, "a new one")
	eq(Loading.instance.shown, 0.0, "from the start")
	Loading._trip += 1
	for i in 60:
		await get_tree().process_frame
	check(is_instance_valid(Loading.instance), "and it stays up")


## A shader first read on the builder's thread can hang the game as it closes.
func test_every_city_material_is_read_before_the_thread() -> void:
	var src := FileAccess.get_file_as_string("res://world/city_materials.gd")
	var pair := RegEx.create_from_string('&"([a-z_]+)": "[a-z_]+"')
	var names := pair.search_all(src.get_slice("var file := {", 1).get_slice("}", 0))
	check(names.size() >= 13, "found the city's list of materials")
	for n in names:
		check(StringName(n.get_string(1)) in Loading.Builder.MATERIALS, n.get_string(1) + " belongs in Loading.Builder.MATERIALS")


## Another scene may take over while a trip waits for the last city's builder.
func test_the_cloth_may_go_while_a_trip_waits() -> void:
	_gate = false
	var b := Loading.Builder.begin(gated, {})
	check(await _until(func() -> bool: return b.at_work()), "a builder at work")
	Loading.go(Loading.PLAY, "Somewhere")
	var l := Loading.instance
	check(await _until(func() -> bool: return l._kept.size() >= 5), "read ahead")
	for i in 5:
		await get_tree().process_frame
	l.queue_free()
	for i in 5:
		await get_tree().process_frame
	_gate = true
	check(await _until(func() -> bool: return not Loading.Builder.busy()), "builder done")
	b.take().free()
	check(not get_tree().current_scene is Play, "nobody is taken along")
