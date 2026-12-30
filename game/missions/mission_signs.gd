class_name MissionSigns
extends RefCounted
## Signs over Ilo take turns: one at a time, danger first, none said twice.

const MOST := 3
const PRIORITY := {"danger": 0, "gold": 1, "info": 2}

var node: Node3D
var _wait: Array = [] ## [text, kind, seconds]
var _now := []
var _left := 0.0


func _init(p_node: Node3D) -> void:
	node = p_node


func busy() -> bool:
	return _left > 0.0 or not _wait.is_empty()


## Whatever was still waiting has been overtaken by events.
func hush() -> void:
	_wait.clear()


func say(text: String, kind := "info", seconds := 3.0) -> void:
	if (not _now.is_empty() and _now[0] == text) or _wait.any(func(e: Array) -> bool: return e[0] == text):
		return
	if kind == "danger" and _left > 0.0 and _now[1] != "danger":
		_left = 0.0
	var i := 0
	while i < _wait.size() and PRIORITY[_wait[i][1]] <= PRIORITY[kind]:
		i += 1
	_wait.insert(i, [text, kind, seconds])
	if _wait.size() > MOST:
		_wait.pop_back()


func tick(dt: float) -> void:
	_left -= dt
	if _left > 0.0:
		return
	_now = []
	if _wait.is_empty() or not is_instance_valid(node):
		return
	_now = _wait.pop_front()
	_left = float(_now[2]) + 0.35
	Events.callout.emit(node, _now[0], _now[1], _now[2])
