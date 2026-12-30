class_name RumourNet
extends RefCounted
## Spreads a description from person to person. Each listener needs to be near
## someone who knows, for a moment, before they know it too. The front moves at
## about HEAR_RADIUS / PASS_DELAY m/s through a dense crowd: slower than a run.

signal heard(id: int, from_id: int, dye: int)

const HEAR_RADIUS := 6.0
const PASS_DELAY := 1.6 ## ~3.7 m/s: beats a walk, loses to a run (6 m/s)
const FORGET_TIME := 75.0

class Person:
	var id := 0
	var pos := Vector3.ZERO
	var knows := -1
	var age := 0.0 ## how old the news is, not how long this person has had it
	var pending := -1
	var pending_left := 0.0
	var pending_from := 0
	var pending_age := 0.0

var people: Dictionary = {}
var _told := false ## somebody is about to hear something


func add(id: int, pos: Vector3) -> void:
	var p := Person.new()
	p.id = id
	p.pos = pos
	people[id] = p


func remove(id: int) -> void:
	people.erase(id)


func move(id: int, pos: Vector3) -> void:
	if people.has(id):
		people[id].pos = pos


func knows(id: int) -> int:
	return people[id].knows if people.has(id) else -1


## `news_age` travels with the story, so a rumour nobody refreshes dies out
## instead of going round for ever.
func tell(id: int, dye: int, from_id := 0, news_age := 0.0) -> void:
	if not people.has(id):
		return
	var p: Person = people[id]
	p.pending = -1
	var fresh := p.knows != dye
	p.knows = dye
	p.age = news_age
	if fresh:
		heard.emit(id, from_id, dye)


## A shout reaches everyone within `radius` at once.
func shout(pos: Vector3, dye: int, radius: float, from_id := 0) -> void:
	for id: int in people:
		if people[id].pos.distance_to(pos) <= radius:
			tell(id, dye, from_id)


func forget_all() -> void:
	for id: int in people:
		people[id].knows = -1
		people[id].pending = -1


func count_knowing(dye: int) -> int:
	var n := 0
	for id: int in people:
		if people[id].knows == dye:
			n += 1
	return n


func tick(dt: float) -> void:
	var due: Array[Person] = []
	var speakers: Array[Person] = []
	var only := -1 ## the one description going round, or -2 when there are several
	for id: int in people:
		var p: Person = people[id]
		if p.knows >= 0:
			p.age += dt
			if p.age > FORGET_TIME:
				p.knows = -1
			else:
				speakers.append(p)
				only = p.knows if only == -1 or only == p.knows else -2
	if speakers.is_empty() and not _told:
		return
	_told = false
	for id: int in people:
		var p: Person = people[id]
		if p.pending >= 0:
			_told = true
			p.pending_age += dt
			p.pending_left -= dt
			if p.pending_left <= 0.0:
				due.append(p)
			continue
		if p.knows >= 0 and p.knows == only:
			continue
		for s in speakers:
			## only news younger than what this person has
			if s.knows != p.knows and (p.knows < 0 or s.age < p.age) \
					and s.pos.distance_squared_to(p.pos) <= HEAR_RADIUS * HEAR_RADIUS:
				p.pending = s.knows
				_told = true
				p.pending_from = s.id
				p.pending_age = s.age
				p.pending_left = PASS_DELAY
				break
	for p in due:
		var d := p.pending
		p.pending = -1
		if p.knows < 0 or p.pending_age < p.age:
			tell(p.id, d, p.pending_from, p.pending_age)
