extends MissionTest
## How long each job keeps somebody busy who has never played it. See
## NewcomerBot for what that number means.

const LEAST := 10.0 ## minutes
const LEAST_AT_FIRST := 8.0 ## the first wash is a short lesson, and nobody loses a minute to being caught any more
const MOST := 16.5
const MOST_AT_LAST := 26.0 ## the finale is the longest on purpose


func _first(job: String, day: int, route: String) -> void:
	var t := await newcomer(job, day, route) / 60.0
	check(t >= (LEAST_AT_FIRST if job == "first_wash" else LEAST) and t <= (MOST_AT_LAST if job == "everyones_colours" else MOST), "%s: %.1f minutes the first time" % [job, t])


func test_first_wash_first() -> void:
	await _first("first_wash", 0, "front")


func test_before_noon_first() -> void:
	await _first("before_noon", 0, "crowd")


func test_swinging_crane_first() -> void:
	await _first("swinging_crane", 0, "dockhand")


func test_high_wind_first() -> void:
	await _first("high_wind", 0, "gangplank")


func test_under_glass_first() -> void:
	await _first("under_glass", 0, "door")


func test_hidden_book_first() -> void:
	await _first("hidden_book", 0, "lane")


func test_running_orange_first() -> void:
	await _first("running_orange", 0, "messenger")


func test_letter_writer_first() -> void:
	await _first("letter_writer", 0, "visitor")


func test_purple_room_first() -> void:
	await _first("purple_room", 0, "purple")


func test_everyones_colours_first() -> void:
	await _first("everyones_colours", 0, "crowd")
