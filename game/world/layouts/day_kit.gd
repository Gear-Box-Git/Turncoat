class_name DayKit
extends RefCounted
## Writes what only one washing day has into a layout's `variants`, with the
## ordinary LayoutKit helpers:
##   DayKit.on(k, 1, func() -> void: k.stall("a", 50, 20))
## Call it as often as you like. Buildings and tweaks cannot vary by day; markers
## are dropped, since a job must find its markers on every day.

const EXTRA := ["boxes", "ramps", "paths"] ## lists LayoutKit does not start with


static func on(k: LayoutKit, day: int, fill: Callable) -> void:
	var whole := k.d
	k.d = LayoutKit.new(k.q).d
	for e: String in EXTRA:
		k.d[e] = []
	fill.call()
	var day_only := k.d
	k.d = whole
	var into: Dictionary = whole.variants.get_or_add(day, {})
	for key: String in day_only:
		if not day_only[key] is Array or (day_only[key] as Array).is_empty():
			continue
		if not whole.has(key):
			whole[key] = []
		if not into.has(key):
			into[key] = []
		(into[key] as Array).append_array(day_only[key])
