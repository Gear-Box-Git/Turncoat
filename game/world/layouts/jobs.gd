extends RefCounted
## What the jobs add to the city: ways up the lookout towers, which are always
## there, and the furniture of one job: a gallery, a notice board, a plank
## between ships. City loads this after the quarters.
##
## Extra keys on top of docs/LAYOUTS.md:
##   boxes  [{at (centre), size, layer (CityShell), tint, surface, basis?}] solid blocks
##   ramps  [{a, b, w}] planks from a to b, top surface on the line
##   paths  [[Vector3, ...]] ways the grid of CityNav cannot see, walked both ways
##   tweaks {building id: {key: value}} changes to a building of another layout

const O := LayoutKit.S
const E := LayoutKit.E
const N := LayoutKit.N
const W := LayoutKit.W
const DAILY := [0, 1, 2]
const CLOTH_AT := [[Vector3(-16.4, 0, 20.8), 0.0], [Vector3(12.0, 0, 24.0), 0.0], [Vector3(-2.0, 0, -17.6), 0.0]] ## the finale: place, yaw
const JOBS := ["first_wash", "before_noon", "swinging_crane", "high_wind", "under_glass",
		"hidden_book", "running_orange", "letter_writer", "purple_room", "everyones_colours"]


## Layouts to add for a day: [always, the job's own].
static func extra(layouts: Array[Dictionary], day: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = [_always(_kit(layouts, Quarter.YELLOW))]
	var job := str(day.get("job", ""))
	if job in JOBS:
		out.append((load("res://world/layouts/jobs.gd") as GDScript).call(StringName("_" + job), _kit(layouts, Quarter.YELLOW), int(day.get("index", 0))))
	return out


static func _kit(layouts: Array[Dictionary], quarter: int) -> LayoutKit:
	var k := LayoutKit.new(quarter)
	for l in layouts:
		for b: Dictionary in l.buildings:
			k.by_id[b.id] = b
	k.d.merge({"boxes": [], "ramps": [], "paths": [], "tweaks": {}})
	return k


static func _box(k: LayoutKit, at: Vector3, size: Vector3, layer := CityShell.PLANK, tint := Color(0.72, 0.6, 0.48), surface := &"wood") -> void:
	k.d.boxes.append({"at": at, "size": size, "layer": layer, "tint": tint, "surface": surface})


static func _always(k: LayoutKit) -> Dictionary:
	k.climb("y8", O, 45.2, "ladder", 0.8)
	k.climb("y12", N, 80.0, "ladder", 0.8)
	k.climb("r12", N, -56.2, "ladder", 0.8)
	k.climb("r17", W, 57.4, "ladder", 0.8)
	k.climb("light", O, -64.3, "ladder", 0.8) # the other one is in the lane behind, where nobody looks
	## a rope ladder up the mast on the middle pier
	k.d.climbs.append({"kind": "net", "pos": Vector3(-64.8, 0, -46.78), "side": O, "size": Vector2(1.3, 9.7), "green": ""})
	return k.d


## A gallery in the market house, with the porters' ramp up to it.
static func _first_wash(k: LayoutKit, _day: int) -> Dictionary:
	_box(k, Vector3(70, 3.1, 33.47), Vector3(15.5, 0.2, 4.46))
	_box(k, Vector3(73.2, 3.1, 36.5), Vector3(1.7, 0.2, 1.62))
	k.d.ramps.append({"a": Vector3(65.4, 0, 36.5), "b": Vector3(72.4, 3.2, 36.5), "w": 1.5})
	for x: float in [63.0, 66.8, 70.0, 77.0]:
		k.prop("pole", x, 35.5, 0.0, 0.0, {"h": 3.1})
	for e: Array in [[74.0, 36.5], [74.0, 35.9]]:
		k.prop("pole", e[0], e[1], 0.0, 0.0, {"h": 3.1})
	_box(k, Vector3(75.4, 3.6, 32.2), Vector3(1.7, 0.8, 0.8), CityShell.PLANK, Color(0.5, 0.36, 0.26))
	k.prop("chair", 75.4, 31.6 + 1.5, 3.2, 180.0)
	k.prop("shelf", 72.6, 31.6, 3.2)
	k.prop("sack", 63.4, 32.2, 3.2)
	k.prop("crate", 64.6, 32.0, 3.2, 14.0)
	k.prop("basket_cloth", 69.0, 32.0, 3.2)
	_box(k, Vector3(66, 7.96, 34), Vector3(1.4, 0.3, 1.4), CityShell.PLANK, Color(0.42, 0.33, 0.26))
	k.marker("ledger", Vector3(75.4, 4.02, 32.25), 0.0)
	k.marker("gallery", Vector3(75.0, 3.2, 34.0), 0.0)
	k.marker("hall_hatch", Vector3(66, 8.15, 34), 0.0)
	k.marker("hall_loft", Vector3(66.4, 3.2, 33.6), -PI * 0.5)
	k.marker("hall_west", Vector3(60.0, 0, 41.7), -PI * 0.5)
	k.marker("hall_east", Vector3(79.8, 0, 36.0), PI * 0.5)
	return k.d


## The notice board south of the well, under a line of yellow.
static func _before_noon(k: LayoutKit, _day: int) -> Dictionary:
	for x: float in [47.2, 52.8]:
		k.prop("pole", x, 55.5, 0.0, 0.0, {"h": 3.7, "solid": true})
	k.line(Vector3(47.2, 3.5, 55.5), Vector3(52.8, 3.5, 55.5), [[Dye.YELLOW, DAILY], [Dye.YELLOW, DAILY]], {"h": 1.6, "w": 2.4})
	for x: float in [48.7, 51.3]:
		k.prop("pole", x, 53.5, 0.0, 0.0, {"h": 2.8, "solid": true})
	k.prop("wall_board", 50, 53.55, 1.75)
	_box(k, Vector3(50, 1.75, 53.5), Vector3(2.7, 1.9, 0.1))
	## a dyers' stand with plank sides, and a beam up to the roof south of the well
	_box(k, Vector3(54.5, 3.3, 54.9), Vector3(2.6, 0.2, 3.4))
	for e: Array in [[53.4, 53.4], [55.6, 53.4], [53.4, 56.4], [55.6, 56.4]]:
		k.prop("pole", e[0], e[1], 0.0, 0.0, {"h": 5.3})
	for e: Array in [[53.25, 55.75, 0.08, 1.7], [55.75, 54.9, 0.08, 3.4], [54.5, 53.25, 2.6, 0.08], [53.8, 56.55, 1.1, 0.08], [53.75, 54.95, 0.96, 0.08]]:
		_box(k, Vector3(e[0], 4.3, e[1]), Vector3(e[2], 1.8, e[3]), CityShell.PLANK, Color(0.62, 0.5, 0.38))
	k.d.beams.append({"a": Vector3(56.9, 6.34, 66.2), "b": Vector3(55.0, 3.44, 56.6)})
	k.marker("notice_stand", Vector3(53.85, 3.4, 55.75), PI * 0.5)
	k.spot("group", Vector3(48.6, 0, 58.2), 0.0, {"count": 4})
	k.marker("notice", Vector3(50, 1.6, 53.75), 0.0)
	k.marker("notice_front", Vector3(50.4, 0, 54.4), 0.0)
	k.marker("crier_post", Vector3(51.4, 0, 56.6), 0.0)
	k.marker("market_steps", Vector3(50.0, 0, 62.0), 0.0)
	return k.d


## A walk out along the crane's arm.
static func _swinging_crane(k: LayoutKit, _day: int) -> Dictionary:
	_arm(k, -33.0)
	_box(k, Vector3(-72.0, 9.25, -33.0), Vector3(1.4, 0.12, 1.6))
	k.d.paths.append([Vector3(-65.2, 7.1, -33.0), Vector3(-66.6, 7.6, -33.0), Vector3(-69.2, 8.4, -33.0), Vector3(-70.9, 8.95, -33.0), Vector3(-72.0, 9.31, -33.0)])
	k.marker("crane_tip", Vector3(-72.0, 9.31, -33.0), PI * 0.5)
	k.marker("crane_loft", Vector3(-57.7, 6.4, -26.0), PI * 0.5)
	k.marker("crane_quay", Vector3(-60.8, 0, -40.8), PI * 0.5)
	k.marker("foreman", Vector3(-59.8, 0, -43.0), PI * 0.5)
	return k.d


static func _arm(k: LayoutKit, z: float) -> void:
	k.d.beams.append({"a": Vector3(-65.7, 7.36, z), "b": Vector3(-72.3, 9.32, z)})


## The mail is kept up the far ship's mast. A plank joins the two ships, and a
## spar runs from the northern crane to the mast.
static func _high_wind(k: LayoutKit, _day: int) -> Dictionary:
	_arm(k, -61.0)
	k.d.beams.append({"a": Vector3(-72.2, 9.3, -61.0), "b": Vector3(-75.4, 8.2, -69.3)})
	k.prop("pier", -79.4, -53.2, 0.02, 0.0, {"n": 7})
	k.d.climbs.append({"kind": "net", "pos": Vector3(-76.62, -0.4, -69.8), "side": W, "size": Vector2(1.5, 8.5), "green": ""})
	k.d.paths.append([Vector3(-65.2, 7.1, -61.0), Vector3(-66.6, 7.6, -61.0), Vector3(-69.2, 8.4, -61.0), Vector3(-71.6, 9.1, -61.0),
			Vector3(-72.3, 9.25, -61.4), Vector3(-73.4, 8.9, -64.1), Vector3(-74.6, 8.45, -67.3), Vector3(-75.4, 8.11, -69.6)])
	# an old sail down the mast, to slide by: nobody has to climb down in a gale
	k.d.banners.append({"top": Vector3(-74.3, 8.1, -69.8), "bottom": Vector3(-74.3, 1.2, -69.8), "normal": Vector3.RIGHT, "w": 1.8, "dye": Dye.NONE, "days": []})
	k.marker("vane_mail", Vector3(-75.1, 8.15, -69.8), 0.0)
	k.marker("vane_nest", Vector3(-75.6, 8.11, -69.7), 0.0)
	k.marker("vane_deck", Vector3(-77.6, -0.4, -69.8), 0.0)
	k.marker("vane_gang", Vector3(-77.6, 0.05, -74.0), 0.0)
	k.marker("trader_deck", Vector3(-79.4, -0.4, -51.6), 0.0)
	k.marker("mail_spar", Vector3(-65.2, 7.1, -61.0), 0.0)
	return k.d


## A trellis to the ridge of the great glasshouse and a pane that opens.
static func _under_glass(k: LayoutKit, _day: int) -> Dictionary:
	k.d.climbs.append({"kind": "trellis", "pos": Vector3(77.55, 0, -70.0), "side": E, "size": Vector2(1.8, 3.15), "green": "vine_a"})
	_box(k, Vector3(74, 0.42, -58.6), Vector3(1.6, 0.84, 0.8), CityShell.PLANK, Color(0.55, 0.5, 0.4))
	k.marker("minutes", Vector3(74, 0.9, -58.6), 0.0)
	k.marker("glass_ridge", Vector3(74.4, 4.75, -63.4), 0.0)
	k.marker("glass_pane", Vector3(74.7, 4.6, -68.0), 0.0)
	k.marker("glass_inside", Vector3(74.2, 0, -68.0), PI)
	k.marker("glass_path", Vector3(74.2, 0, -63.6), PI)
	k.marker("glass_talk", Vector3(74.0, 0, -60.4), 0.0)
	return k.d


## Short posts for the lamps behind the old house, elsewhere every night (see the def).
static func _hidden_book(k: LayoutKit, day: int) -> Dictionary:
	for at: Vector2 in [[Vector2(20.6, -62.6), Vector2(28.4, -62.8), Vector2(16.2, -60.6)], [Vector2(23.4, -65.2), Vector2(16.4, -57.0), Vector2(33.0, -58.4)], [Vector2(28.4, -62.8), Vector2(23.4, -65.2), Vector2(33.0, -58.4)]][day]:
		k.prop("pole", at.x, at.y, 0.0, 0.0, {"h": 1.7})
	k.marker("brick", Vector3(24.27, 1.25, -60.02), PI)
	k.marker("brick_front", Vector3(24.3, 0, -61.2), 0.0)
	k.marker("hale", Vector3(31.4, 0, -61.6), PI * 0.5)
	k.marker("lamp_lane", Vector3(17.0, 0, -62.4), 0.0)
	k.marker("wall_top", Vector3(24.0, 2.3, -64.0), PI)
	k.marker("oda_ridge", Vector3(25.5, 12.1, -55.0), 0.0)
	return k.d


## The registry on the ground floor of the red tower, and a balcony above it.
static func _running_orange(k: LayoutKit, _day: int) -> Dictionary:
	_orange_lane(k)
	## an undyed sheet at either end, so that the lane is a place to change in
	k.line(Vector3(-63.6, 3.3, 16.1), Vector3(-63.6, 3.3, 19.98), [[Dye.NONE, DAILY]], {"w": 3.3})
	k.prop("pole", -63.6, 16.1, 0.0, 0.0, {"h": 3.5})
	k.cross("r10", "r12", -54.9, "low", [[Dye.NONE, DAILY]], {"w": 3.3})
	k.d.tweaks["r12"] = {"hollow": 1, "doors": [{"side": W, "at": 0.0, "kind": "b", "open": true}, {"side": E, "at": 2.0}]}
	_box(k, Vector3(-64.65, 9.5, 28.8), Vector3(1.3, 0.2, 2.6), CityShell.STONE, Color(0.9, 0.84, 0.76), &"stone")
	_box(k, Vector3(-64.05, 10.75, 28.8), Vector3(0.16, 2.2, 1.2), CityShell.PAINT, Color(0.4, 0.16, 0.12))
	k.d.beams.append({"a": Vector3(-66.4, 9.95, 36.5), "b": Vector3(-64.8, 9.75, 29.9)})
	## boarded in on both sides, so that nobody in the court sees who crosses
	var along := Vector3(1.6, 0, -6.6).normalized()
	for x: float in [-0.95, 0.95]:
		k.d.boxes.append({"at": Vector3(-65.37 + x, 10.85, 32.15), "size": Vector3(0.08, 2.0, 3.7), "basis": Basis.looking_at(along), "layer": CityShell.PLANK, "tint": Color(0.72, 0.34, 0.26), "surface": &"wood"})
	k.d.paths.append([Vector3(-67.0, 10.6, 38.0), Vector3(-66.4, 9.95, 36.3), Vector3(-65.7, 9.87, 33.4), Vector3(-65.0, 9.78, 30.6), Vector3(-64.8, 9.6, 29.2)])
	_box(k, Vector3(-56.0, 0.42, 26.0), Vector3(0.8, 0.84, 2.0), CityShell.PLANK, Color(0.45, 0.28, 0.2))
	k.prop("shelf", -58.5, 20.55, 0.0)
	k.prop("shelf", -60.6, 20.55, 0.0)
	k.prop("shelf", -58.5, 30.45, 0.0, 180.0)
	k.prop("shelf", -60.6, 30.45, 0.0, 180.0)
	k.prop("chair", -55.0, 26.0, 0.0, 90.0)
	## a rack of files: whoever comes in by the balcony has time to look round it
	_box(k, Vector3(-59.3, 1.1, 28.3), Vector3(3.2, 2.2, 0.4), CityShell.PLANK, Color(0.5, 0.36, 0.26))
	k.marker("refusal", Vector3(-56.1, 0.88, 25.7), 0.0)
	k.marker("registry_in", Vector3(-62.0, 0, 25.5), -PI * 0.5)
	k.marker("registry_door", Vector3(-65.6, 0, 25.5), -PI * 0.5)
	k.marker("registry_sill", Vector3(-64.75, 9.6, 28.9), -PI * 0.5)
	k.marker("registry_back", Vector3(-58.6, 0, 29.5), -PI * 0.5)
	k.marker("registrar", Vector3(-60.4, 0, 22.4), PI * 0.5)
	return k.d


## Red and yellow across the lane north of the red tower, wet every day: one
## hides the other.
static func _orange_lane(k: LayoutKit) -> void:
	k.cross("r10", "r12", -61.0, "low", [[Dye.RED, DAILY]], {"w": 3.0})
	k.cross("r10", "r12", -58.0, "low", [[Dye.YELLOW, DAILY]], {"w": 3.0})


## Yellow next to the red on a flat roof, where nobody watches a coat change.
static func _letter_writer(k: LayoutKit, _day: int) -> Dictionary:
	k.roof_line("r5", "x", 36.8, [[Dye.YELLOW, DAILY]], {"t": 0.3})
	_box(k, Vector3(-67.4, 9.72, 58.4), Vector3(1.5, 0.24, 1.5), CityShell.PLANK, Color(0.42, 0.33, 0.26))
	k.marker("jail_hatch", Vector3(-67.4, 9.84, 58.4), 0.0)
	k.marker("jail_roof", Vector3(-68.9, 9.6, 59.4), PI)
	k.marker("jail_floor", Vector3(-67.8, 0, 59.4), PI * 0.5)
	k.marker("cell_latch", Vector3(-71.0, 1.2, 57.1), 0.0)
	k.marker("cell_front", Vector3(-71.0, 0, 58.3), 0.0)
	k.marker("jailer", Vector3(-68.2, 0, 63.6), PI)
	return k.d


## A ladder left against the east side of the dome.
static func _purple_room(k: LayoutKit, _day: int) -> Dictionary:
	k.d.climbs.append({"kind": "ladder", "pos": Vector3(2.4, 0, 8.0), "side": E, "size": Vector2(0.8, 10.35), "green": ""})
	k.d.paths.append([Vector3(-8, 0, 8) + CityDome.at_facet(5.15, 9.2, 9.6), Vector3(-8, 0, 8) + CityDome.at_facet(4.5, 9.2, 9.6), Vector3(-8, 0, 8) + CityDome.at_facet(3.9, 9.3, 9.6), Vector3(-8, 0, 8) + CityDome.at_facet(3, 9.2, 9.6), Vector3(-8, 0, 8) + CityDome.at_facet(3, 7.2, 9.6), Vector3(-8, 0, 8) + CityDome.at_facet(2.6, 5.4, 9.6)])
	for f: float in [3.0, 4.0, 5.0, 5.62]: # the painters' screen
		var bs := Basis(Vector3.UP, deg_to_rad(15.0 * f))
		k.d.boxes.append({"at": Vector3(-8, 0, 8) + CityDome.at_facet(f, 10.32, 10.6), "size": Vector3(2.8 if f <= 5.0 else 0.95, 2.0, 0.08), "basis": bs, "layer": CityShell.PLANK, "tint": Color(0.8, 0.74, 0.62), "surface": &"wood"})
	for e: Array in [["court", -9.0, 32.3, 0.0, 1.0], ["corner", 26.3, 23.0, 1.0, 0.0], ["garden", 32.5, -3.3, 0.0, -1.0], ["street", 58.0, -3.3, 0.0, -1.0], ["south", 33.0, 46.7, 0.0, -1.0], ["far", 46.7, 24.2, -1.0, 0.0]]:
		_porch(k, "dry_" + str(e[0]), Vector3(e[1], 0, e[2]), Vector3(e[3], 0, e[4]))
	k.marker("dome_ladder", Vector3(3.6, 0, 8.0), -PI * 0.5)
	k.marker("dome_ladder_top", Vector3(-8, 0, 8) + CityDome.at_facet(5.15, 9.2, 9.6), 0.0)
	k.marker("letter_side", Vector3(-8.5, 9.6, 11.0), 0.0)
	return k.d


## A roof on two posts over a doorway. `wall` points from it to the house.
static func _porch(k: LayoutKit, id: String, at: Vector3, wall: Vector3) -> void:
	var along := Vector3(absf(wall.z), 0, absf(wall.x))
	_box(k, at + Vector3(0, 2.75, 0), Vector3(1.5, 0.14, 1.5) + along * 1.1, CityShell.PLANK, Color(0.5, 0.36, 0.26))
	for s: float in [-1.15, 1.15]:
		var foot := at + along * s - wall * 0.62
		k.prop("pole", foot.x, foot.z, 0.0, 0.0, {"h": 2.7})
	k.marker(id, at, 0.0)


## Four steps to read from, one towards each quarter.
static func _everyones_colours(k: LayoutKit, day: int) -> Dictionary:
	var at := {"yellow": Vector3(3.6, 0, 19.0), "red": Vector3(-22.6, 0, 14.0), "blue": Vector3(-14.0, 0, -10.6), "green": Vector3(1.0, 0, -9.4)}
	for q: String in at:
		_box(k, at[q] + Vector3(0, 0.2, 0), Vector3(1.6, 0.4, 1.6), CityShell.STONE, Color(0.9, 0.84, 0.74), &"stone")
		k.marker("step_" + q, at[q] + Vector3(0, 0.4, 0), 0.0)
	k.roof_line("r7", "x", 41.6, [[Dye.BLUE, DAILY]]) # behind the red: a judge's coat, out of sight
	# yellow by itself in a corner of that roof, clear of the way down
	for x: float in [-7.6, -4.7]:
		k.prop("pole", x, 35.6, 9.6, 0.0, {"h": 2.8, "solid": true})
	k.line(Vector3(-7.6, 12.25, 35.6), Vector3(-4.7, 12.25, 35.6), [[Dye.YELLOW, DAILY]], {"h": 2.25, "w": 2.4})
	k.roof_line("b14", "x", -32.4, [[Dye.YELLOW, [2]]]) # on the day the big cloth hangs on the garden side
	k.roof_line("b14", "x", -36.6, [[Dye.BLUE, [2]]])
	k.marker("read_balcony", Vector3(-8, 0, 8) + CityDome.at_facet(1, 9.3, 9.6), 0.0)
	k.marker("mordant_end", Vector3(-8, 0, 21.4), 0.0)
	# where Oda has hung the big cloth: another side of the square each day
	var line: Array = CLOTH_AT[day]
	for s: float in [-5.3, 5.3]:
		var foot: Vector3 = line[0] + Vector3.RIGHT.rotated(Vector3.UP, line[1]) * s
		k.prop("pole", foot.x, foot.z, 0.0, 0.0, {"h": 2.6, "solid": true})
	k.line(line[0] + Vector3(0, 2.42, 0) + Vector3.LEFT.rotated(Vector3.UP, line[1]) * 5.3, line[0] + Vector3(0, 2.42, 0) + Vector3.RIGHT.rotated(Vector3.UP, line[1]) * 5.3, [])
	k.marker("big_cloth", line[0], line[1])
	_painters(k)
	return k.d


## The painters are at the dome: a ladder up to the balcony, another up the
## tower on the court side, a plank across to the next tower, and a dust sheet
## to slide down by.
static func _painters(k: LayoutKit) -> void:
	var dome := Vector3(-8, 0, 8)
	_box(k, Vector3(-17.45, 4.6, 8.0), Vector3(1.5, 9.2, 2.6), CityShell.PLANK, Color(0.62, 0.5, 0.38)) # boarded in, so that nobody gets behind the ladder
	k.d.climbs.append({"kind": "ladder", "pos": Vector3(-18.4, 0, 8.0), "side": W, "size": Vector2(0.8, 10.35), "green": ""})
	k.d.paths.append([dome + CityDome.at_facet(18.85, 9.2, 9.6), dome + CityDome.at_facet(19.5, 9.2, 9.6), Vector3(-15.6, 9.6, 13.2)])
	var west := dome + CityDome.at_facet(21, 11.35, 0)
	var east := dome + CityDome.at_facet(3, 11.35, 0)
	_box(k, Vector3(-15.6, 13.95, 14.12), Vector3(1.2, 8.7, 0.1), CityShell.PLANK, Color(0.66, 0.55, 0.42))
	k.d.climbs.append({"kind": "ladder", "pos": Vector3(-15.6, 9.6, 14.04), "side": N, "size": Vector2(0.8, 8.9), "green": ""})
	for t: Vector3 in [west, east]:
		_box(k, t + Vector3(0, 20.0, 0), Vector3(0.8, 3.0, 0.8), CityShell.STONE, Color(0.9, 0.84, 0.74), &"stone")
	k.d.beams.append({"a": Vector3(west.x + 1.5, 18.62, 17.2), "b": Vector3(east.x - 1.5, 18.62, 17.2)})
	k.d.banners.append({"top": Vector3(east.x + 2.1, 18.46, east.z), "bottom": Vector3(east.x + 2.1, 1.6, east.z), "normal": Vector3.RIGHT, "w": 2.2, "dye": Dye.NONE, "days": []})
	k.marker("tower_west", Vector3(west.x - 0.2, 18.5, west.z + 1.3), 0.0)
	k.marker("tower_east", Vector3(east.x + 0.2, 18.5, east.z + 1.3), 0.0)
	k.marker("painters_foot", Vector3(-19.6, 0, 8.0), PI * 0.5)
