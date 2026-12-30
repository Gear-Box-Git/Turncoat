extends TestCase
## Moves strung together carry Ilo faster; stopping or stumbling ends it.

const F := Vector3.FORWARD


func _bench() -> MoveBench:
	var b := MoveBench.new()
	b.visuals = false
	add_child(b)
	return b


## Low walls to vault, one after another, with run held.
func test_a_chain_of_vaults_runs_faster_than_a_sprint() -> void:
	var b := _bench()
	b.floor_at(0.0, 200.0)
	for k in 8:
		b.box(Vector3(-3, 0, -8.0 - k * 6.0), Vector3(6, 0.9, 0.4))
	var p := b.spawn(Vector3(0, 0.05, 0))
	var best := {"v": 0.0}
	b.drive(func(i: PlayerIntent, q: Player, _dt: float) -> void:
		i.dir = F
		i.run = true
		best.v = maxf(best.v, q.speed()))
	await b.until(func() -> bool: return p.global_position.z < -56.0, 900)
	check(p.global_position.z < -56.0, "got to %s" % p.global_position)
	check(best.v > MoveTune.SPRINT + 0.05 and best.v <= MoveTune.SPRINT + MoveTune.CHAIN_SPEED + 0.1, "top speed %.2f" % best.v)
	await b.ticks(60 * 7)
	near(p.speed(), MoveTune.SPRINT, 0.05, "back to a plain sprint with nothing to jump")
	eq(p.chain.links, 0, "links after a long flat run")
	b.queue_free()


func test_hopping_on_the_spot_earns_nothing() -> void:
	var b := _bench()
	b.floor_at(0.0, 200.0)
	var p := b.spawn(Vector3(0, 0.05, 0))
	await b.ticks(20)
	var c := {"n": 0}
	b.drive(func(i: PlayerIntent, q: Player, _dt: float) -> void:
		c.n += 1
		i.dir = F
		i.run = true
		i.jump = q.is_on_floor() and c.n % 8 == 0)
	await b.ticks(60 * 5)
	check(p.chain.links <= 1, "%d links from hopping" % p.chain.links)
	b.queue_free()


func test_stopping_and_stumbling_break_the_chain() -> void:
	var b := _bench()
	b.floor_at(0.0, 200.0)
	b.box(Vector3(-3, 0, -8.0), Vector3(6, 0.9, 0.4))
	b.box(Vector3(-3, 0, -14.0), Vector3(6, 0.9, 0.4))
	var p := b.spawn(Vector3(0, 0.05, 0))
	var go := {"on": true}
	b.drive(func(i: PlayerIntent, _q: Player, _dt: float) -> void:
		i.dir = F if go.on else Vector3.ZERO
		i.run = go.on)
	await b.until(func() -> bool: return p.global_position.z < -16.0, 400)
	check(p.chain.links >= 1, "links after a vault: %d" % p.chain.links)
	go.on = false
	await b.ticks(20)
	check(p.chain.links >= 1, "a short pause is forgiven")
	await b.ticks(50)
	eq(p.chain.links, 0, "links after standing still")
	p.chain.links = 5
	p.go(&"ground", {"busy": &"stumble", "time": 0.4})
	eq(p.chain.links, 0, "links after a stumble")
	p.chain.links = 5
	p.chain.level = 0.8
	p.warp(p.global_transform)
	check(p.chain.links == 0 and p.top_speed() == MoveTune.SPRINT, "nothing left of the chain somewhere else")
	b.queue_free()
