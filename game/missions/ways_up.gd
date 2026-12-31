class_name WaysUp
extends RefCounted
## Where the way up begins to every goal that is high above the street: the foot
## of the ladder or trellis, and where to go on from up there. The goal sign
## stands there until the player has got that far. The ways into a job's main
## target are not in here: finding those is the job. But for the purple room,
## where the job itself has shown the front door.
## Made with game/missions/dev/ways.gd, by place, so that a goal which moves
## without its way simply has none. test_mission_defs.gd asks for the rest.

const LOW := 3.0 ## metres below the goal that count as not up there yet
const NEAR := 16.0 ## from a roof this near one can see the way oneself
const STAIRS := 5.0 ## less than a roof above the last foot of the way: already on the stairs
const NEXT := 13.0 ## metres from which the next ladder up counts as the next one

const FEET := {
	Vector3i(36, 8, 41): [Vector3(27, 0, 35)], # before_noon look/0
	Vector3i(63, 9, 41): [Vector3(53, 0, 32)], # before_noon look/1
	Vector3i(36, 8, 59): [Vector3(33, 0, 74)], # before_noon look/2
	Vector3i(22, 10, 61): [Vector3(33, 0, 74), Vector3(30, 7.1, 61)], # before_noon paste
	Vector3i(57, 6, 74): [Vector3(65, 0, 75)], # before_noon paste
	Vector3i(86, 6, 61): [Vector3(75, 0, 63)], # before_noon paste
	Vector3i(-16, 19, 17): [Vector3(-19, 0, 8), Vector3(-16, 9.6, 13)], # everyones_colours climb, everyones_colours tie_west
	Vector3i(85, 13, 9): [Vector3(80, 0, 3)], # everyones_colours double
	Vector3i(-52, 11, -73): [Vector3(-59, 0, -68)], # everyones_colours double
	Vector3i(-57, 17, 59): [Vector3(-61, 0, 57)], # everyones_colours double
	Vector3i(19, 6, 33): [Vector3(27, 0, 35)], # everyones_colours look/0
	Vector3i(-8, 10, 11): [Vector3(-8, 0, 19.5), Vector3(-4.2, 0, 14.6)], # purple_room seal: the front door, which the late judge has just shown
	Vector3i(-15, 10, 34): [Vector3(-15, 0, 32)], # everyones_colours look/1, purple_room look/1
	Vector3i(0, 19, 17): [Vector3(-19, 0, 8), Vector3(-16, 9.6, 13)], # everyones_colours tie_east
	Vector3i(30, 7, 12): [Vector3(27, 0, 35)], # first_wash home
	Vector3i(38, 7, 41): [Vector3(27, 0, 35)], # first_wash look/0
	Vector3i(66, 12, 54): [Vector3(77, 0, 67)], # first_wash look/1
	Vector3i(58, 6, 36): [Vector3(53, 0, 32)], # first_wash page
	Vector3i(59, 6, 74): [Vector3(65, 0, 75)], # first_wash page
	Vector3i(42, 13, 33): [Vector3(45, 0, 39)], # first_wash page
	Vector3i(35, 7, -39): [Vector3(27, 0, -42)], # hidden_book home, under_glass home
	Vector3i(35, 10, -67): [Vector3(36, 0, -65)], # hidden_book look/0
	Vector3i(36, 6, -59): [Vector3(47, 0, -59)], # hidden_book look/1
	Vector3i(24, 6, -83): [Vector3(21, 0, -81)], # hidden_book look/2
	Vector3i(43, 14, -85): [Vector3(34, 0, -83)], # hidden_book tower
	Vector3i(84, 10, -59): [Vector3(83, 0, -49)], # hidden_book tower
	Vector3i(19, 10, -33): [Vector3(16, 0, -40)], # hidden_book tower
	Vector3i(-63, 17, -89): [Vector3(-64.3, 0, -85.4)], # high_wind flag
	Vector3i(-45, 7, -9): [Vector3(-31, 0, -14), Vector3(-41.8, 6.4, -9)], # high_wind last letter
	Vector3i(-36, 6, -36): [Vector3(-31, 0, -42)], # high_wind last letter
	Vector3i(-20, 7, -46): [Vector3(-26, 0, -60), Vector3(-20, 6.4, -52)], # high_wind last letter
	Vector3i(-57, 10, -67): [Vector3(-59, 0, -68)], # high_wind look/0
	Vector3i(-54, 9, -55): [Vector3(-59, 0, -60)], # high_wind look/1
	Vector3i(-65, 10, -47): [Vector3(-65, 0, -46)], # high_wind loose_a
	Vector3i(-37, 12, -86): [Vector3(-59, 0, -68)], # high_wind loose_a
	Vector3i(-65, 7, -33): [Vector3(-59, 0, -28), Vector3(-57.2, 6.4, -23)], # high_wind loose_b
	Vector3i(-61, 7, -58): [Vector3(-59, 0, -60), Vector3(-56.6, 6.4, -55.6)], # high_wind loose_b
	Vector3i(-28, 7, -70): [Vector3(-44, 0, -66), Vector3(-33.4, 6.4, -70)], # high_wind loose_b
	Vector3i(-37, 7, -47): [Vector3(-31, 0, -42), Vector3(-37, 6.4, -41.8)], # high_wind loose_c
	Vector3i(-37, 12, -56): [Vector3(-41, 0, -50)], # high_wind loose_c
	Vector3i(-85, 11, 77): [Vector3(-83, 0, 81)], # letter_writer bram
	Vector3i(-56, 14, 44): [Vector3(-67, 0, 35)], # letter_writer bram
	Vector3i(-84, 11, 72): [Vector3(-83, 0, 81)], # letter_writer bram
	Vector3i(-84, 10, 72): [Vector3(-83, 0, 81)], # letter_writer slip_c
	Vector3i(-85, 10, 77): [Vector3(-83, 0, 81)], # letter_writer slip_c
	Vector3i(-56, 13, 44): [Vector3(-67, 0, 35)], # letter_writer slip_c
	Vector3i(-62, 10, 83): [Vector3(-60, 0, 79)], # letter_writer look/0
	Vector3i(-70, 13, 83): [Vector3(-77, 0, 91)], # letter_writer look/1
	Vector3i(-83, 10, 73): [Vector3(-83, 0, 81)], # letter_writer look/2
	Vector3i(-38, 10, 76): [Vector3(-35, 0, 78)], # letter_writer pens
	Vector3i(-24, 16, 76): [Vector3(-31, 0, 79)], # letter_writer pens
	Vector3i(-90, 10, 30): [Vector3(-81, 0, 31)], # letter_writer pens
	Vector3i(-74, 23, 26): [Vector3(-77, 0, 12), Vector3(-73, 9.6, 12.6)], # letter_writer tower_a
	Vector3i(-56, 17, 56): [Vector3(-61, 0, 57)], # letter_writer tower_b
	Vector3i(-58, 17, 23): [Vector3(-56, 0, 19)], # letter_writer tower_c
	Vector3i(-30, 10, 23): [Vector3(-31, 0, 17)], # purple_room look/0
	Vector3i(-25, 11, 58): [Vector3(-31, 0, 65)], # running_orange bram
	Vector3i(-69, 11, 12): [Vector3(-77, 0, 12)], # running_orange bram
	Vector3i(-31, 11, 20): [Vector3(-31, 0, 17)], # running_orange ivy
	Vector3i(-45, 13, 35): [Vector3(-45, 0, 33)], # running_orange bell_a
	Vector3i(-72, 10, 36): [Vector3(-67, 0, 35)], # running_orange look/0
	Vector3i(-62, 15, 72): [Vector3(-61, 0, 57)], # running_orange look/1
	Vector3i(-57, 10, -38): [Vector3(-59, 0, -34)], # swinging_crane look/0
	Vector3i(-54, 9, -53): [Vector3(-59, 0, -60)], # swinging_crane look/1
	Vector3i(-57, 7, -59): [Vector3(-59, 0, -60)], # swinging_crane look/2
	Vector3i(-54, 9, -88): [Vector3(-59, 0, -89)], # swinging_crane mark_b
	Vector3i(-38, 6, -72): [Vector3(-44, 0, -66)], # swinging_crane mark_b
	Vector3i(-38, 6, -9): [Vector3(-31, 0, -14)], # swinging_crane mark_b
	Vector3i(-52, 7, -21): [Vector3(-45, 0, -20)], # swinging_crane sal
	Vector3i(44, 7, -51): [Vector3(47, 0, -59)], # under_glass label_a
	Vector3i(13, 7, -51): [Vector3(16, 0, -59)], # under_glass label_b
	Vector3i(38, 14, -83): [Vector3(34, 0, -83)], # under_glass label_c
	Vector3i(62, 6, -70): [Vector3(54, 0, -65)], # under_glass look/0
	Vector3i(62, 9, -55): [Vector3(65, 0, -52)], # under_glass look/1
	Vector3i(83, 10, -55): [Vector3(83, 0, -49)], # under_glass look/2
}


static func feet(goal: Vector3) -> Array:
	return FEET.get(Vector3i((goal + Vector3.ONE * 0.5).floor()), [])


## The next place to go for somebody at `from`: the goal itself once it is near
## in height, or on the way up a ladder.
static func next(goal: Vector3, from: Vector3, climbing: bool) -> Vector3:
	var way := feet(goal)
	if way.is_empty() or from.y > goal.y - LOW and Vector2(goal.x - from.x, goal.z - from.z).length() < NEAR: # as high, but over the street, is not there
		return goal
	var i := 0
	for k in range(1, way.size()): # only from the roofs next to it: another roof as high is no nearer
		if from.y > (way[k] as Vector3).y - 1.0 and Vector2(way[k].x - from.x, way[k].z - from.z).length() < NEXT:
			i = k
	var at: Vector3 = way[i]
	if i == way.size() - 1 and from.y > at.y + 1.2 and from.y < at.y + STAIRS and Vector2(at.x - from.x, at.z - from.z).length() < NEXT:
		return goal
	if climbing or Vector2(at.x - from.x, at.z - from.z).length() < 2.6 and absf(at.y - from.y) < 1.8:
		return way[i + 1] if i + 1 < way.size() else goal
	return at
