class_name MissionDef
extends RefCounted
## The ten jobs, as data. `all()` lists them in order; each lives in
## defs/<id>.gd as `static func data() -> Dictionary`:
##
##   id, title, quarter (Quarter), blurb (one or two lines for the job book)
##   brief    [[who, text], ...] heard on setting out
##   closing  [[who, text], ...] heard when it is done
##   crowd    how many people, if not the usual number
##   start    marker; exit: marker to be thrown out at (else the nearest edge)
##   days     three of {name, wet [Dye], weather, wind 0..1, wardens 8..12,
##            patrols (words for the job book), extra {any key a stage may read}}
##   people, parties, zones and things may have days [0..2]: only then
##   people, parties   see MissionCast
##   zones    see MissionZone
##   things   see MissionThing
##   sights   see MissionScout
##   stages   in order, each {id, type, title, text, days?, ...}:
##     scout    at ([roofs]), sights [ids], need 2: look the place over from
##              any high spot; skipped when a job already done is replayed
##     gather   of [thing ids], need (all): use them in any order; things have
##              `stage` so that they wait for it
##     reach    at (marker or [markers]), r 2.0
##     take     thing: use it; `among` [ids] when it is one of several and
##              finding out which is the job. swap: the same, held still for `seconds` 1.2
##     listen   at, r, lines [[who, text], ...], each 4 s, close by and not noticed
##     wear     dye
##     escape   at, r: get there with nobody looking
##     shake    person, shout, at (somewhere to hide), lead 3.5 s: then this coat
##              is wanted; done when it is not, by a change or by lying low
##     tail     party (once, held), near 6, far 32: follow until it gets there
##     deliver  thing: hand it over
##     escort   person, to: they walk there by themselves while you keep the
##              wardens busy; at: where you meet
##     any stage may also have
##       say     [[who, text], ...] when it begins
##       hint    shown on the target
##       nudges  up to three, for whoever is stuck: see MissionNudge
##       clock   {seconds, say, text, thing}: when it runs out the bell rings
##               and the target becomes `thing`; nothing is lost
##       done    effects when it is finished (see MissionRunner.effect)
##       or      a second thing that will do as well
##       main    true for the stage whose way in counts
##   routes   three or more of
##     {id, name, plain (needs no colour), hint,
##      gate   [conditions] which must all have come true before the main stage
##             is done: {at, r, dy}, {used: thing}, {cut, r}, {dye}, {blend},
##             {carry}, {party}; `weight` seconds in favour of
##             this way when two would do
##      bot    {stage id: [goals]} for RouteBot; a stage without goals is done
##             the obvious way}
##   letter   Quarter whose letter this job delivers, or -1
##   tool     what Oda gives afterwards; reward: the words for it
##   script   optional: a def may have static setup(r), tick(r, dt),
##            entered(r, stage id) and used(r, thing id) for what data cannot say
##
## Text is plain words; a `who` of "Ilo" or "Oda" needs nobody to be near.

const IDS := ["first_wash", "before_noon", "swinging_crane", "high_wind", "under_glass",
		"hidden_book", "running_orange", "letter_writer", "purple_room", "everyones_colours"]
const TYPES := ["scout", "gather", "shake", "tail", "reach", "take", "swap", "listen", "wear", "escape", "deliver", "escort"]

static var _all: Array = []


static func all() -> Array:
	if _all.is_empty():
		for id: String in IDS:
			var s := script_of(id)
			if s != null:
				_all.append(s.call(&"data"))
	return _all


static func script_of(id: String) -> GDScript:
	var p := "res://missions/defs/%s.gd" % id
	return load(p) as GDScript if ResourceLoader.exists(p) else null


static func find(id: String) -> Dictionary:
	for d: Dictionary in all():
		if d.id == id:
			return d
	return {}


static func route(d: Dictionary, id: String) -> Dictionary:
	for r: Dictionary in d.routes:
		if r.id == id:
			return r
	return {}
