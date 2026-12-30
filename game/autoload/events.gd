extends Node
## Signal bus. Systems talk through here so they stay independent.

signal coat_changed(from_dye: int, to_dye: int, mixed: bool, pos: Vector3)
signal coat_expired(old_dye: int)
signal change_witnessed(npc: Node3D, new_dye: int)
signal suspicion_changed(from_level: int, to_level: int)
signal wanted_changed(dye: int)
signal rumour_heard(npc: Node3D, dye: int)
signal bark(npc: Node3D, text: String, kind: String) ## kind: talk, whisper, shout
signal player_caught()
signal player_thrown_out(pos: Vector3)
signal player_fell(pos: Vector3)
signal player_state(state: StringName)
signal player_landed(speed: float, surface: StringName)
signal footstep(pos: Vector3, surface: StringName, loud: float)
signal cloth_touched(cloth: Node3D, wet: bool)
signal line_cut(cloth: Node3D)
signal cloth_marked(cloth: Node3D, on: bool)
signal quarter_entered(quarter: int)
signal objective_changed(title: String, text: String)
signal mission_event(id: StringName, data: Dictionary)
signal prompt(actions: Array) ## [[action, text], ...]
signal callout(node: Node3D, text: String, kind: String, seconds: float) ## kind: info, gold, danger
signal subtitle(speaker: String, text: String, seconds: float)
signal weather_changed(raining: bool, wind: float)
signal checkpoint(data: Dictionary)
