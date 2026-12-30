class_name AmbienceMix
extends Node
## Air of the place: beds per quarter, wind by strength, rain, and stray gulls and pigeons.

const BEDS: Array[String] = ["market", "courts", "harbour", "garden", "sea", "wind_soft", "wind_strong", "rain", "rain_roof", "rain_eaves", "attic", "dome"]
const FADE := {"rain": 2.5, "rain_eaves": 0.5} ## seconds; a doorway is one step away

var place := "none" ## none, city, attic, dome
var quarter := 0
var raining := false
var covered := false ## the player stands under a roof of some kind
var wind := 0.3
var height := 0.0 ## player's height above the street
var pool: SoundPool
var _players: Dictionary = {}
var _level: Dictionary = {}
var _bird := 6.0
var _gust := 0.0
var _bell := 25.0


func targets() -> Dictionary:
	var out := {}
	match place:
		"attic":
			out = {"attic": 1.0, "rain_roof": 0.8 if raining else 0.0, "wind_soft": 0.2}
		"dome":
			out = {"dome": 1.0, "rain_roof": 0.35 if raining else 0.0}
		"city":
			var hush := (0.35 if raining else 1.0) * clampf(1.0 - height / 45.0, 0.45, 1.0)
			var w := clampf(wind + (0.12 if quarter == 2 else 0.0) + height * 0.012, 0.0, 1.0)
			out = {
				["market", "courts", "harbour", "garden"][clampi(quarter, 0, 3)]: hush,
				"sea": 1.0 if quarter == 2 else (0.22 if quarter == 3 else 0.07),
				"wind_soft": clampf(0.25 + w, 0.0, 0.8),
				"wind_strong": smoothstep(0.3, 1.0, w) * (0.75 + 0.25 * sin(_gust * 0.4)),
				"rain": 1.0 if raining else 0.0,
				"rain_eaves": 1.0 if raining and covered else 0.0,
			}
	return out


func advance(dt: float, listener: Vector3) -> void:
	_gust += dt
	var t := targets()
	for bed in BEDS:
		var goal: float = t.get(bed, 0.0)
		var now: float = _level.get(bed, 0.0)
		if goal <= 0.0 and now <= 0.0:
			continue
		now = move_toward(now, goal, dt / float(FADE.get(bed, 3.5)))
		_level[bed] = now
		var p: AudioStreamPlayer = _players.get(bed)
		if p == null and now > 0.0:
			var s := load("res://assets/audio/amb/%s.ogg" % bed) as AudioStreamOggVorbis
			s.loop = true
			p = AudioStreamPlayer.new()
			p.stream = s
			p.bus = &"Ambience"
			add_child(p)
			p.play(randf() * s.get_length() * 0.9)
			_players[bed] = p
		if p and now <= 0.0:
			p.queue_free()
			_players.erase(bed)
		elif p:
			p.volume_db = linear_to_db(now * (1.0 - 0.7 * level("rain_eaves")) if bed == "rain" else now)
	if place == "city" and not raining:
		_birds(dt, listener)
	if place == "city" and quarter == 1:
		_tower_bell(dt, listener)


func level(bed: String) -> float:
	return _level.get(bed, 0.0)


## The red tower counts out the clerks' day.
func _tower_bell(dt: float, listener: Vector3) -> void:
	_bell -= dt
	if _bell > 0.0 or pool == null:
		return
	_bell = randf_range(55.0, 95.0)
	var tower := Vector3(-59, 17, 25)
	pool.at("courts_bell", listener + (tower - listener).limit_length(120.0), -6.0, 1.0, &"Ambience")


func _birds(dt: float, listener: Vector3) -> void:
	_bird -= dt
	if _bird > 0.0 or pool == null:
		return
	_bird = randf_range(5.0, 13.0) if quarter == 2 else randf_range(14.0, 34.0)
	var a := randf() * TAU
	var pos := listener + Vector3(cos(a) * 26.0, randf_range(8.0, 18.0), sin(a) * 26.0)
	if quarter == 2 or (height > 7.0 and randf() < 0.35):
		pool.at("gull", pos, -3.0, 1.0, &"Ambience")
	elif quarter == 1:
		pool.at(["pigeon", "wings"].pick_random(), pos * Vector3(1, 0, 1) + Vector3(0, listener.y + 4.0, 0), -2.0, 1.0, &"Ambience")
