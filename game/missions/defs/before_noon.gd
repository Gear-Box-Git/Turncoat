extends RefCounted
## 2. A forged notice to swap on the board by the well before the bell rings.
## Late is not lost: then the crier has it in his hand.

const Y := Dye.YELLOW


static func data() -> Dictionary:
	return {
		"id": "before_noon", "title": "Before noon", "quarter": Quarter.YELLOW,
		"blurb": "A notice by the well says the harbour calls the market thieves. The crier reads it out at noon. Swap it first.",
		"start": "home_yellow", "start_at": [Vector3(33.6, 6.45, 11.4), Vector3(44.0, 6.45, 68.0)],
		"brief": [["Oda", "At noon the crier reads that out loud. By one, nobody buys fish."], ["Ilo", "And what does ours say?"],
			["Oda", "Lost, one grey goose, answers to Bernard."], ["Ilo", "Have we lost a goose?"], ["Oda", "We have now."]],
		"closing": [["Joss", "Seven years I thought she was still angry."], ["Ilo", "She thought you were."],
			["Joss", "Then who wrote me the other one?"], ["Oda", "That is the question, Ilo. Take this flask. You'll be needing a splash of something."]],
		"days": [
			{"name": "Thursday", "wet": [Y], "weather": "Clear", "wind": 0.35, "wardens": 8, "patrols": "The crier minds the board"},
			{"name": "Friday", "wet": [Y, Dye.RED], "weather": "Overcast", "wind": 0.6, "wardens": 10, "patrols": "A warden stands by the well"},
			{"name": "Market day", "wet": [Y, Dye.BLUE], "weather": "Clear", "wind": 0.2, "wardens": 12, "patrols": "Everybody is here, wardens too"},
		],
		"people": [
			{"id": "crier", "model": "folk_e", "name": "Crier Bottom", "at": "crier_post", "wears": Y, "days": [0],
				"turns": [["notice", 6.0], [Vector3(50, 0, 66), 11.0], [Vector3(60, 0, 60), 6.0]]},
			{"id": "crier", "model": "folk_e", "name": "Crier Bottom", "at": "crier_post", "wears": Y, "days": [1],
				"turns": [["notice", 5.0], [Vector3(40, 0, 60), 7.0], ["notice", 3.0], [Vector3(50, 0, 66), 9.0]]},
			{"id": "crier", "model": "folk_e", "name": "Crier Bottom", "at": Vector3(48.4, 0, 57.0), "wears": Y, "days": [2],
				"turns": [[Vector3(50, 0, 66), 8.0], ["notice", 7.0], [Vector3(42, 0, 64), 7.0]]},
			{"id": "wellwarden", "model": "warden", "name": "Warden", "at": Vector3(53.6, 0, 48.6), "days": [1], "turns": [[Vector3(58, 0, 44), 9.0], ["yellow_well", 6.0]]},
			{"id": "greta", "model": "folk_b", "name": "Marguerite", "at": Vector3(46.4, 0, 40.9), "face": Vector3(49, 0, 38), "wears": Y},
			{"id": "joss", "model": "folk_d", "name": "Joss", "at": Vector3(-30.2, 0, -8.6), "face": "blue_start", "wears": Dye.BLUE},
			{"id": "goose_man", "model": "folk_f", "name": "Old Fenn", "at": Vector3(40.2, 0, 63.4), "face": Vector3(46, 0, 62), "wears": Y},
		],
		"zones": [
			{"id": "board", "guard": "crier", "boxes": [[Vector3(50, 1.6, 54.7), Vector3(5.6, 3.4, 2.6)]], "pass": [{"dye": Y, "walk": true}, {"dye": Y, "blend": true}],
				"warn": "Mind the paper! That's for market folk.", "patience": 2.2},
		],
		"things": [
			{"id": "notice", "at": "notice", "look": "letter", "scale": 1.7, "yaw": 0.0, "text": "Swap the notice", "stand": "notice_front", "from": "swap",
				"lines": [["Ilo", "Lost, one goose. There. And what are you, tucked in behind?"], ["Ilo", "\"Dear Joss, I am sorry about the boat...\" This is the real one."]]},
			{"id": "copy", "on": "crier", "text": "Swap the crier's paper", "seconds": 0.8, "from": "never",
				"lines": [["Crier Bottom", "Hear ye! Lost... one grey goose?"], ["Ilo", "Terrible news. And this was folded up behind it."]]},
			{"id": "goose", "at": Vector3(63.0, 6.45, 71.0), "look": "basket", "text": "Look in the basket", "moment": true, "found": "Bernard",
				"lines": [["Ilo", "There is a goose in this basket. A grey one."], ["Ilo", "Bernard?"], ["Ilo", "Oh dear."]]},
			{"id": "fenn", "on": "goose_man", "text": "Ask about his empty yard", "moment": true, "found": "A good turn",
				"lines": [["Old Fenn", "Grey. About so high. Bites."], ["Ilo", "Try the roof across the square."], ["Old Fenn", "He does like a view."]]},
			{"id": "greta", "on": "greta", "text": "Buy a pear", "moment": true, "found": "A pear",
				"lines": [["Marguerite", "No charge. You carried my basket."], ["Ilo", "Did you really call his boat a bathtub?"], ["Marguerite", "I said I was sorry I did!"]]},
			{"id": "joss", "on": "joss", "text": "Give Joss his sister's letter", "from": "letter"},
		],
		"stages": [
			{"id": "look", "type": "reach", "title": "Before noon", "text": "Find a roof with a view of the notice board", "at": [Vector3(44.0, 6.4, 68.0), Vector3(56.0, 6.4, 68.0)], "r": 4.0, "hint": "A view of the well"},
			{"id": "swap", "type": "swap", "main": true, "thing": "notice", "title": "The notice", "text": "Swap the forged notice before the bell", "hint": "Notice board",
				"say": [["Ilo", "One board, one crier, one line of washing right above it. Hello, washing."]],
				"clock": {"seconds": 240.0, "thing": "copy", "text": "The crier has the notice. Swap the paper in his hand",
					"say": [["Crier Bottom", "Hear ye, hear ye! In a moment. Where are my glasses?"], ["Ilo", "Plan B, then."]]}},
			{"id": "away", "type": "escape", "title": "Away", "text": "Leave the market and cross the square to the harbour", "at": "edge_yellow", "r": 5.0, "hint": "The square"},
			{"id": "letter", "type": "deliver", "thing": "joss", "title": "Seven years late", "text": "Bring Marguerite's letter to her brother Joss at the harbour gate", "hint": "Joss",
				"done": [{"event": "letter_delivered", "data": {"quarter": Quarter.YELLOW}}]},
		],
		"routes": [
			{"id": "crowd", "name": "Through the crowd", "plain": false, "hint": "In yellow you are one of the readers", "gate": [{"dye": Y}],
				"bot": {"swap": [{"dye": Y}, {"to": Vector3(49.0, 0, 60.0)}, {"use": "*", "pace": "walk"}]}},
			{"id": "over", "name": "Over the lines", "plain": true, "hint": "A plank runs from the south roof to the drying stand", "gate": [{"at": "notice_stand", "r": 1.6, "dy": 0.8}],
				"bot": {"swap": [{"to": "notice_stand", "r": 0.4}, {"until": "looks_away", "limit": 60.0}, {"use": "*"}]}},
			{"id": "cut", "name": "Under the washing", "plain": true, "hint": "Cut the line over the board", "gate": [{"cut": "notice", "r": 5.0}],
				"bot": {"swap": [{"cut": "notice_stand", "skip": "is_cut"}, {"use": "*"}]}},
		],
		"letter": Quarter.YELLOW, "tool": "flask", "reward": "Flask: one splash of a dye you choose at home",
	}


## The crier has just turned his back on the board.
static func looks_away(r: MissionRunner) -> bool:
	var n := r.cast.person("crier")
	var to := (r.place("notice") - n.position) * Vector3(1, 0, 1)
	return n.gaze.is_finite() and to.normalized().dot(((n.gaze - n.position) * Vector3(1, 0, 1)).normalized()) < -0.2


static func is_cut(r: MissionRunner) -> bool:
	return not r.city.cloths().any(func(c: Cloth) -> bool: return not c.gone and c.centre().distance_to(Vector3(50, 3, 55.5)) < 3.0)


## The bell: he takes the paper down and goes looking for his glasses.
static func rang(r: MissionRunner) -> void:
	var n := r.cast.person("crier")
	n.goto("yellow_well").wait(6.0).goto("crier_post").wait(8.0)
	n.look.carry(false)
