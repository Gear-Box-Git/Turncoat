class_name JobBook
extends RefCounted
## The jobs as the screens need them: MissionDef's data, tidied and in words.

const DAY_NAMES := ["Monday", "Tuesday", "Wednesday"]
const WINDS := [[0.3, "still air"], [0.5, "a breeze"], [0.75, "windy"], [INF, "half a gale"]]

static var _cache: Array = []


static func all() -> Array:
	if _cache.is_empty():
		_cache = tidy(MissionDef.all())
	return _cache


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
	return i >= 0 and i < int(Save.data.unlocked)


static func is_done(id: String) -> bool:
	return Save.data.jobs.has(id) and Save.data.jobs[id].done


static func tidy(raw: Array) -> Array:
	var out: Array = []
	for j: Variant in raw:
		if not (j is Dictionary and str(j.get("id", "")) != ""):
			continue
		var days: Array = []
		for d: Variant in j.get("days", []):
			if d is Dictionary:
				days.append({"name": str(d.get("name", DAY_NAMES[mini(days.size(), 2)])), "wet": dyes(d.get("wet")),
					"weather": UiKit.cap(str(d.get("weather", "Clear"))), "patrols": _patrols(d.get("patrols", "The usual wardens")),
					"wind": wind_words(float(d.get("wind", 0.4)))})
		while days.size() < 3:
			days.append({"name": DAY_NAMES[days.size()], "wet": [], "weather": "Clear", "patrols": "The usual wardens", "wind": "a breeze"})
		var routes: Array = []
		for r: Variant in j.get("routes", []):
			if r is Dictionary:
				routes.append({"id": str(r.get("id", "")), "name": str(r.get("name", r.get("id", ""))),
					"plain": bool(r.get("plain", false)), "hint": str(r.get("hint", ""))})
		var q: Variant = j.get("quarter", 0)
		out.append({"id": str(j.id), "title": str(j.get("title", j.id)), "quarter": quarter(q),
			"blurb": str(j.get("blurb", "")), "days": days, "routes": routes,
			"letter": int(j.get("letter", -1)), "tool": str(j.get("tool", "")), "reward": str(j.get("reward", ""))})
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


static func wind_words(w: float) -> String:
	for r: Array in WINDS:
		if w < r[0]:
			return r[1]
	return ""


## The job after which Oda lends a tool; empty if none does.
static func giver(tool_id: String) -> Dictionary:
	for j: Dictionary in all():
		if j.tool == tool_id:
			return j
	return {}


## Best time over all days, or 0.
static func best(id: String) -> float:
	var out := INF
	for t: float in Save.data.jobs.get(id, {}).get("best", {}).values():
		out = minf(out, t)
	return out if out < INF else 0.0
