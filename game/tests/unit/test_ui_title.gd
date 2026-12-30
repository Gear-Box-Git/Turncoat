extends TestCase
## The title: the menu first, the city when it is ready, and nothing left
## behind whenever somebody leaves.

var _quality: int
var _shake: float


func _enter_tree() -> void:
	_quality = Settings.get_v("quality")
	_shake = Settings.get_v("shake")
	Settings.set_v("quality", 2)


func _exit_tree() -> void:
	Settings.set_v("quality", _quality)
	Settings.set_v("shake", _shake)


static func broken(_day: Dictionary) -> City:
	return null


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _until(what: Callable, limit := 1800) -> bool:
	for i in limit:
		if what.call():
			return true
		OS.delay_msec(2) # the builder runs in real time, frames here do not
		await get_tree().process_frame
	return false


func test_city_takes_over_while_the_menu_works() -> void:
	var save := Save.data.duplicate(true)
	var suspicion := Game.suspicion
	var t := Title.new()
	add_child(t)
	await _frames(3)
	var at := get_viewport().gui_get_focus_owner()
	check(at != null and t.page.is_ancestor_of(at), "the menu can be used at once")
	check(t._line != null and t.live.city == null, "over the washing line")
	check(await _until(func() -> bool: return t.live._live), "the city comes")
	check(t._line == null, "and the washing line goes")
	eq(Game.city, t.live.city, "it is the real city")
	check(t.live.crowd.people.size() > 20, "with people in it")
	eq(get_viewport().gui_get_focus_owner(), at, "the choice stays where it was")
	check(await _until(func() -> bool: return t._cover.color.a < 0.01), "the cover opens")
	var cam := t.live.cam.global_position
	t._cut()
	check(await _until(func() -> bool: return t.live.shot == 1 and t._cover.color.a < 0.01), "next shot")
	check(t.live.cam.global_position.distance_to(cam) > 5.0, "from somewhere else")
	Settings.set_v("shake", 0.0)
	await _frames(2)
	cam = t.live.cam.global_position
	await _frames(20)
	eq(t.live.cam.global_position, cam, "stands still without camera shake")
	t.queue_free()
	await _frames(3)
	check(Game.city == null, "no city left behind")
	eq(Game.suspicion, suspicion, "same suspicion")
	eq(Game.suspicion.level, Suspicion.Level.CALM, "still calm")
	eq(Save.data, save, "the save is untouched")


func test_shots_keep_clear_of_the_menu() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	for s: Dictionary in TitleCity.SHOTS:
		cam.fov = s.fov
		for k: float in [0.0, 1.0]:
			cam.look_at_from_position((s.from as Vector3).lerp(s.to, k), s.look)
			cam.force_update_transform()
			var p := cam.global_transform.affine_inverse() * ((s.ilo[0] as Vector3) + Vector3.UP)
			var x: float = p.x / -p.z / (tan(deg_to_rad(s.fov * 0.5)) * 16.0 / 9.0) # -1 left edge .. 1 right edge
			check(p.z < 0.0 and x > -0.2 and x < 0.85, "Ilo stands right of the menu: %.2f" % x)
	cam.queue_free()


func test_leaving_during_the_build() -> void:
	for wait: int in [0, 1, 8]:
		var t := Title.new()
		add_child(t)
		await _frames(wait)
		t.queue_free()
		await _frames(3)
		check(Game.city == null, "left after %d frames" % wait)
	var t := Title.new()
	add_child(t)
	check(await _until(func() -> bool: return t.live._builder != null and t.live._builder.at_work()), "the builder starts")
	var b := t.live._builder
	var id := b.get_instance_id()
	var t0 := Time.get_ticks_msec()
	t.queue_free()
	await _frames(3)
	check(Time.get_ticks_msec() - t0 < 150, "nobody waits for it: %d ms" % (Time.get_ticks_msec() - t0))
	check(is_instance_valid(b) and b.at_work(), "it is still being built")
	check(await _until(func() -> bool: return not is_instance_id_valid(id)), "and thrown away when done")
	check(Game.city == null and not Loading.Builder.busy() and Loading.Builder.stuck.is_empty(), "nothing left")


func test_leaving_while_the_city_moves_in() -> void:
	var t := Title.new()
	add_child(t)
	check(await _until(func() -> bool: return t.live.city != null and t.live.city.is_inside_tree()), "city is in")
	t.queue_free()
	await _frames(5)
	check(Game.city == null, "and out again")


func test_a_failed_city_leaves_the_washing() -> void:
	var t := Title.new()
	t.maker = broken
	add_child(t)
	check(await _until(func() -> bool: return not t.live.building()), "it gives up")
	await _frames(5)
	check(t._line != null and t._cover.color.a < 0.01, "washing still there, nothing covered")
	t.queue_free()
	await _frames(2)


func test_low_quality_stays_light() -> void:
	Settings.set_v("quality", 0)
	var t := Title.new()
	add_child(t)
	await _frames(3)
	check(t.live == null and t._line != null, "no city is built")
	t.queue_free()
	await _frames(2)
