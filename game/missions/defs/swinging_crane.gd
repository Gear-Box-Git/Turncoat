extends RefCounted
## 3. The manifest is nailed in a crate, and the crate is on a crane that will
## not stop. It hangs at the loft roof, over the water by the arm, and low at
## the quay, always in that order and back.

const B := Dye.BLUE
const LOFT := Vector3(-59.3, 6.25, -26.0)
const TIP := Vector3(-74.1, 8.2, -33.0)
const QUAY := Vector3(-62.2, 0.75, -41.6)


static func data() -> Dictionary:
	return {
		"id": "swinging_crane", "title": "The swinging crane", "quarter": Quarter.BLUE,
		"blurb": "The forged letters come in by sea. The shipping manifest says for whom. It is nailed inside a crate that hasn't stood still all week.",
		"start": "home_blue", "start_at": [Vector3(-35.0, 6.45, -40.5), Vector3(-51.0, 6.45, -23.0)], # clear of the drying posts
		"brief": [["Oda", "The manifest is in the crate on the big crane."], ["Ilo", "Which crate?"], ["Oda", "The one that's moving."],
			["Ilo", "Of course it is."]],
		"closing": [["Oda", "Two hundred reams of paper, four colours of wax."], ["Ilo", "Four? That's one for each quarter."],
			["Oda", "Read who signed for it."], ["Ilo", "\"M.\" He didn't even try."]],
		"days": [
			{"name": "Low tide", "wet": [B], "weather": "Clear", "wind": 0.35, "wardens": 8, "patrols": "The foreman counts everybody"},
			{"name": "Fog lifting", "wet": [B, Dye.YELLOW], "weather": "Overcast", "wind": 0.6, "wardens": 10, "patrols": "Two men on the quay"},
			{"name": "Evening shift", "wet": [B, Dye.RED], "weather": "Dusk", "wind": 0.5, "wardens": 12, "patrols": "A warden under the crane"},
		],
		"people": [
			{"id": "foreman", "model": "folk_d", "name": "Foreman Hobb", "at": "foreman", "wears": B, "days": [0, 1], "turns": [[Vector3(-62, 0, -40), 9.0], [Vector3(-60, 0, -52), 6.0], [Vector3(-72, 0, -44), 5.0]]},
			{"id": "foreman", "model": "folk_d", "name": "Foreman Hobb", "at": Vector3(-60.4, 0, -37.4), "wears": B, "days": [2], "turns": [[Vector3(-62, 0, -42), 8.0], [Vector3(-64, 0, -30), 7.0]]},
			{"id": "mate", "model": "folk_a", "name": "Docker", "at": Vector3(-63.4, 0, -45.2), "wears": B, "days": [1], "turns": [[Vector3(-62, 0, -41), 7.0], [Vector3(-70, 0, -47), 7.0]]},
			{"id": "under", "model": "warden", "name": "Warden", "at": Vector3(-62.6, 0, -30.6), "days": [2], "turns": [[Vector3(-60, 0, -36), 8.0], [Vector3(-60, 0, -20), 8.0]]},
			{"id": "oda", "model": "oda", "name": "Oda", "at": Vector3(-30.6, 0, -8.4), "face": "blue_start", "wears": Dye.NONE},
			{"id": "wren", "model": "folk_c", "name": "Pilot Wren", "at": Vector3(-61.4, 0, -52.2), "face": Vector3(-72, 0, -52), "wears": B},
		],
		"zones": [
			{"id": "quay", "guard": "foreman", "boxes": [[Vector3(-62.4, 1.5, -41.2), Vector3(6.4, 3.4, 5.6)]], "pass": [{"dye": B, "walk": true}],
				"warn": "Hard hats and blue coats only, friend. You've got neither."},
		],
		"things": [
			{"id": "manifest", "at": LOFT + Vector3(0, 0.85, 0), "look": "letter", "scale": 1.6, "text": "Take the manifest", "from": "manifest", "reach": 0.7,
				"lines": [["Ilo", "One manifest. Thank you, crane."]]},
			{"id": "wren", "on": "wren", "text": "Ask about the weather", "moment": true, "found": "Harbour talk",
				"lines": [["Pilot Wren", "Dry year, we offered the gardens a free crossing. Not one word back."], ["Ilo", "Maybe they never heard."], ["Pilot Wren", "Hm. Maybe nobody told them."]]},
			{"id": "gull", "at": Vector3(-56.4, 10.3, -74.6), "look": "", "reach": 1.4, "text": "Look out to sea", "moment": true, "found": "The view over the ships",
				"lines": [["Ilo", "Three ships, one crane, eleven thousand gulls."], ["Ilo", "You can see all four quarters from here. They look like one town."]]},
			{"id": "net", "at": Vector3(-49.0, 6.5, -58.6), "look": "basket", "text": "Read the label on the basket", "moment": true, "found": "Letter scrap",
				"lines": [["Ilo", "\"Return to sender. Contents: pears. Sender: Marguerite.\" Seven years of pears?"]]},
			{"id": "home", "on": "oda", "text": "Give Oda the manifest", "from": "home"},
		],
		"stages": [
			{"id": "look", "type": "reach", "title": "The harbour", "text": "Get a look at the crane from a roof near the quay", "at": [Vector3(-51.0, 6.4, -23.0), Vector3(-55.0, 9.6, -70.0)], "r": 5.0, "hint": "A view of the crane"},
			{"id": "manifest", "type": "take", "main": true, "thing": "manifest", "title": "The swinging crane", "text": "Take the manifest from the crate on the hook", "hint": "The crate",
				"say": [["Ilo", "Loft roof. Out over the water. Down to the quay. And round again."], ["Ilo", "It stops three times. I only need one."]]},
			{"id": "away", "type": "escape", "title": "Away from the quay", "text": "Lose anybody who is looking and head back towards the square", "at": Vector3(-28.6, 0, -16.0), "r": 6.0, "hint": "The harbour gate"},
			{"id": "home", "type": "deliver", "thing": "home", "title": "Paper and wax", "text": "Show Oda the manifest at the harbour gate", "hint": "Oda"},
		],
		"routes": [
			{"id": "dockhand", "name": "As a dockhand", "plain": false, "hint": "In blue, wait for it at the quay", "gate": [{"at": "crane_quay", "r": 3.5}, {"dye": B}],
				"bot": {"manifest": [{"dye": B}, {"to": "crane_quay", "pace": "walk"}, {"until": "at_quay", "limit": 80.0}, {"use": "*", "stand": "crane_quay", "pace": "walk"}]}},
			{"id": "rigging", "name": "Out along the crane", "plain": true, "hint": "The arm reaches over the water, and so does the crate", "gate": [{"at": "crane_tip", "r": 2.0}],
				"bot": {"manifest": [{"to": "crane_tip", "by": "roof"}, {"until": "at_tip", "limit": 80.0}, {"use": "*", "stand": "crane_tip"}]}},
			{"id": "loft", "name": "From the net loft", "plain": true, "hint": "It swings right past the loft roof", "gate": [{"at": "crane_loft", "r": 3.2}],
				"bot": {"manifest": [{"to": "crane_loft", "by": "roof"}, {"until": "at_loft", "limit": 80.0}, {"use": "*", "stand": "crane_loft"}]}},
		],
		"letter": -1, "tool": "", "reward": "",
	}


static func setup(r: MissionRunner) -> void:
	var l := SwingLoad.new()
	var stay: float = [6.0, 5.0, 4.5][Game.day_index]
	l.setup([{"at": LOFT, "seconds": stay}, {"at": TIP, "seconds": stay}, {"at": QUAY, "seconds": stay}, {"at": TIP, "seconds": stay}], Vector3(-65.2, 12.2, -33.0))
	r.city.add_child(l)
	r.play.add_mover(l)
	r.flags_node["load"] = l
	var t := r.thing("manifest")
	t.reparent(l)
	t.position = Vector3(0, SwingLoad.SIZE.y * 0.5 + 0.12, 0)


static func _load(r: MissionRunner) -> SwingLoad:
	return r.flags_node["load"]


static func _waits(r: MissionRunner, stops: Array) -> bool:
	var l := _load(r)
	return l.still and l.stop in stops and l._t < 2.0


static func at_loft(r: MissionRunner) -> bool:
	return _waits(r, [0])


static func at_tip(r: MissionRunner) -> bool:
	return _waits(r, [1, 3])


static func at_quay(r: MissionRunner) -> bool:
	return _waits(r, [2])
