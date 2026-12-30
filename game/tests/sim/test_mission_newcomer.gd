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


func test_under_glass_first() -> void:
	await _first("under_glass", 0, "door")


func test_hidden_book_first() -> void:
	await _first("hidden_book", 0, "lane")


func test_running_orange_first() -> void:
	await _first("running_orange", 0, "messenger")
