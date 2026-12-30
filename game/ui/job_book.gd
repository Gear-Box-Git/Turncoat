class_name JobBook
extends RefCounted
## Job data for the screens. Reads MissionDef when it is there, tidies what it
## gets, and otherwise uses the built-in list below.

const SOURCE := "res://missions/mission_def.gd"
const DAY_NAMES := ["Monday", "Tuesday", "Wednesday"]
## id, title, quarter, blurb
const FALLBACK := [
	["first_wash", "First wash", 0, "Carry a basket across the market and learn what wet cloth does to a coat."],
	["fruit_seller", "The fruit seller's note", 0, "A letter waits under the oranges. The stall is watched."],
	["red_stairs", "The red stairs", 1, "Climb to the judge's balcony while the court is sitting."],
	["harbour_bell", "The harbour bell", 2, "Ring it once, from the top of the crane, and be gone."],
	["glasshouse", "The glasshouse", 3, "The neighbours see everything. Find the one path they do not."],
	["two_coats", "Two coats", 2, "Follow the courier through two quarters without being the same person twice."],
	["wet_paint", "Wet paint", 1, "The wardens are looking for orange. Give them orange, somewhere else."],
	["long_line", "The long line", 3, "One washing line runs from the gardens to the square. Get across before it is taken in."],
	["purple_room", "The Purple Room", 1, "Steal the sealed letter from the top floor of the Red Dome. Purple only."],
	["every_letter", "Every letter", 0, "Bring the last letters home and see who comes to the square."],
]

static var _cache: Array = []


static func all() -> Array:
	if _cache.is_empty():
		var raw: Variant = null
		if ResourceLoader.exists(SOURCE):
			var s: Variant = load(SOURCE)
			if s is GDScript and s.can_instantiate():
				raw = s.call("all")
		_cache = tidy(raw) if raw is Array and not raw.is_empty() else fallback()
	return _cache


static func forget() -> void:
	_cache = []


static func index_of(id: String) -> int:
	var jobs := all()
	for i in jobs.size():
		if jobs[i].id == id:
			return i
	return -1


static func find(id: String) -> Dictionary:
	var i := index_of(id)
	return {} if i < 0 else all()[i]


## The job the player should do next: the first open one not yet done.
static func next_id() -> String:
	var jobs := all()
	for i in jobs.size():
		if is_open(i) and not is_done(jobs[i].id):
			return jobs[i].id
	return jobs[0].id if not jobs.is_empty() else ""


static func is_open(i: int) -> bool:
	return i < int(Save.data.unlocked)


static func is_done(id: String) -> bool:
	return Save.data.jobs.has(id) and Save.data.jobs[id].done


static func fallback() -> Array:
	var out: Array = []
	for i in FALLBACK.size():
		var r: Array = FALLBACK[i]
		var wet := [[Dye.YELLOW, Dye.BLUE], [Dye.RED, Dye.BLUE], [Dye.RED, Dye.YELLOW]]
		out.append({"id": r[0], "title": r[1], "quarter": r[2], "blurb": r[3],
			"days": [{"name": "Monday", "wet": wet[i % 3], "weather": "Clear", "patrols": "Few wardens"},
				{"name": "Tuesday", "wet": wet[(i + 1) % 3], "weather": "Windy", "patrols": "Wardens on the roofs"},
				{"name": "Wednesday", "wet": wet[(i + 2) % 3], "weather": "Rain later", "patrols": "Double patrols"}],
			"routes": [{"id": "street", "name": "Along the street"}, {"id": "roof", "name": "Over the roofs"},
				{"id": "plain", "name": "Without a colour"}]})
	return tidy(out)


static func tidy(raw: Array) -> Array:
	var out: Array = []
	for j: Variant in raw:
		if not (j is Dictionary and str(j.get("id", "")) != ""):
			continue
		var days: Array = []
		for d: Variant in j.get("days", []):
			if d is Dictionary:
				days.append({"name": str(d.get("name", DAY_NAMES[mini(days.size(), 2)])), "wet": dyes(d.get("wet")),
					"weather": UiKit.cap(str(d.get("weather", "Clear"))), "patrols": _patrols(d.get("patrols", "The usual wardens"))})
		while days.size() < 3:
			days.append({"name": DAY_NAMES[days.size()], "wet": [], "weather": "Clear", "patrols": "The usual wardens"})
		var routes: Array = []
		for r: Variant in j.get("routes", []):
			if r is Dictionary:
				routes.append({"id": str(r.get("id", "")), "name": str(r.get("name", r.get("id", "")))})
		var q: Variant = j.get("quarter", 0)
		out.append({"id": str(j.id), "title": str(j.get("title", j.id)), "quarter": quarter(q),
			"blurb": str(j.get("blurb", "")), "days": days, "routes": routes})
	return out


static func quarter(q: Variant) -> int:
	if q is String:
		for i in 4:
			if Dye.label(Quarter.dye(i)) == q.to_lower() or Quarter.NAMES[i].to_lower() == q.to_lower():
				return i
		return 0
	return clampi(int(q), 0, 3) if q is int or q is float else 0


static func dyes(v: Variant) -> Array:
	var out: Array = []
	if v is Array:
		for x: Variant in v:
			var d := Dye.from_name(x) if x is String else (int(x) if x is int or x is float else 0)
			if d > 0 and d <= 6 and not out.has(d):
				out.append(d)
	return out


static func _patrols(v: Variant) -> String:
	if v is int or v is float:
		return "%d patrols" % int(v) if int(v) != 1 else "1 patrol"
	return UiKit.cap(str(v)) if v is String else "The usual wardens"


static func wet_words(wet: Array) -> String:
	if wet.is_empty():
		return "Nothing hangs wet"
	var names: Array[String] = []
	for d: int in wet:
		names.append(Dye.label(d))
	if names.size() > 1:
		var tail: String = names.pop_back()
		return UiKit.cap("%s and %s hang wet" % [", ".join(names), tail])
	return UiKit.cap("%s hangs wet" % names[0])
