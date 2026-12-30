extends MissionTest
## How long each job keeps somebody busy who has never played it. See
## NewcomerBot for what that number means.

const LEAST := 10.0 ## minutes
const MOST := 16.5


func _first(job: String, day: int, route: String) -> void:
	var t := await newcomer(job, day, route) / 60.0
	check(t >= LEAST and t <= MOST, "%s: %.1f minutes the first time" % [job, t])


func test_first_wash_first() -> void:
	await _first("first_wash", 0, "front")


func test_letter_writer_first() -> void:
	await _first("letter_writer", 0, "visitor")


func test_purple_room_first() -> void:
	await _first("purple_room", 0, "purple")


func test_everyones_colours_first() -> void:
	await _first("everyones_colours", 0, "crowd")
