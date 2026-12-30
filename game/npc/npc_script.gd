class_name NpcScript
extends RefCounted
## Orders for one person: a queue filled by missions and an optional timetable.

enum Op { SAY, GOTO, WAIT, FACE, ACT }

const READ_SPEED := 14.0 ## characters a second

var npc: Npc
var hold := false
var _queue: Array[Array] = []
var _now: Array = []
var _left := 0.0
var _lines: Array = []
var _steps: Array = []
var _length := 0.0
var _last_clock := -1.0


func _init(who: Npc) -> void:
	npc = who


func add(op: int, value: Variant, extra: Variant = null) -> void:
	_queue.append([op, value, extra])


func busy() -> bool:
	return hold or not _now.is_empty() or not _queue.is_empty() or not _steps.is_empty()


func clear() -> void:
	_queue.clear()
	_now = []
	_steps = []
	hold = false
	npc.gesture = &""
	npc.stop()


func set_routine(steps: Array, length: float) -> void:
	_steps = steps.duplicate()
	_steps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.at) < float(b.at))
	_length = length
	_last_clock = -1.0


func tick(dt: float) -> void:
	_timetable()
	if _now.is_empty():
		if _queue.is_empty():
			return
		_now = _queue.pop_front()
		_begin()
		return
	_left -= dt
	match _now[0]:
		Op.GOTO:
			if not npc.walking():
				_finish()
		Op.SAY:
			if _left <= 0.0:
				if _lines.is_empty():
					npc.gesture = &""
					_finish()
				else:
					_speak()
		_:
			if _left <= 0.0:
				npc.gesture = &""
				_finish()


func _begin() -> void:
	var v: Variant = _now[1]
	match _now[0]:
		Op.SAY:
			_lines = v.duplicate() if v is Array else [str(v)]
			_left = 0.0
		Op.GOTO:
			if float(_now[2]) > 0.0:
				npc.pace = _now[2]
			npc.halt = 0.0
			npc.walk_to(place_of(v))
		Op.WAIT:
			_left = float(v)
		Op.FACE:
			npc.gaze = place_of(v)
			_left = 0.35
		Op.ACT:
			npc.gesture = v
			_left = float(_now[2])


func _speak() -> void:
	var line := str(_lines.pop_front())
	_left = clampf(line.length() / READ_SPEED, 1.4, 6.0)
	npc.gesture = &"talk"
	Events.subtitle.emit(npc.person_name, line, _left)


func _finish() -> void:
	_now = []
	if _queue.is_empty():
		npc.script_done.emit()


func _timetable() -> void:
	if _steps.is_empty():
		return
	var t := npc.crowd.clock
	if _length > 0.0:
		t = fmod(t, _length)
	if _last_clock < 0.0:
		## joining late: take up the latest step that has begun
		var latest := -1
		for i in _steps.size():
			if float(_steps[i].at) <= t:
				latest = i
		if latest < 0 and _length > 0.0:
			latest = _steps.size() - 1
		if latest >= 0:
			_do(_steps[latest])
	elif t < _last_clock:
		_run(_last_clock, INF)
		_run(-1.0, t)
	else:
		_run(_last_clock, t)
	_last_clock = t


func _run(after: float, until: float) -> void:
	for s: Dictionary in _steps:
		if float(s.at) > after and float(s.at) <= until:
			_do(s)


func _do(s: Dictionary) -> void:
	if s.has("goto"):
		add(Op.GOTO, s.goto, float(s.get("pace", 0.0)))
	if s.has("face"):
		add(Op.FACE, s.face)
	if s.has("say"):
		add(Op.SAY, s.say)
	if s.has("act"):
		add(Op.ACT, StringName(s.act), float(s.get("for", 2.0)))


static func place_of(v: Variant) -> Vector3:
	if v is Vector3:
		return v
	if v is Transform3D:
		return v.origin
	if v is Node3D:
		return v.global_position
	if Game.city and Game.city.has_method(&"marker"):
		var t: Transform3D = Game.city.call(&"marker", v)
		return t.origin
	push_warning("No such place: %s" % str(v))
	return Vector3.ZERO
