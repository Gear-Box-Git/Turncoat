class_name WaterSheet
extends MeshInstance3D
## The harbour's surface. Swaps between the full and the cheap water as the quality setting changes.


func _enter_tree() -> void:
	Settings.changed.connect(_on_setting)
	material_override = CityMaterials.water()


func _exit_tree() -> void:
	Settings.changed.disconnect(_on_setting)


func _on_setting(key: String) -> void:
	if key == "quality":
		material_override = CityMaterials.water()
